// Vite builds the web page's script and stylesheet (main.ts, style.css) and serves the page in
// development. The page itself is built by Typst (see build.sh):
//
//   npm run build   build.sh writes index.html and the PDF into _site/, then `vite build`
//                   adds main.js and style.css beside them.
//   npm run dev     `typst watch` rebuilds the page and the PDF into .site-dev/ whenever the
//                   report or its data change; this server serves them with main.ts compiled
//                   on the fly and reloads the page after each rebuild. Editing model.py,
//                   backtest.py, hourly.py or congestion.py reruns them, which rewrites the JSON the report reads.

import { spawn, type ChildProcess } from "node:child_process";
import { existsSync, mkdirSync, readFileSync, statSync, watch } from "node:fs";
import { extname, join, resolve } from "node:path";
import { defineConfig, type Plugin, type ViteDevServer } from "vite";

/** The repository's root, one level up: Vite serves and builds from there. */
const ROOT = resolve(import.meta.dirname, "..");
/** The report, compiled to both the page and the PDF. */
const REPORT = "line2-vs-401-cost-per-rider.typ";
/** The PDF's name beside the page (PDF-NAME in the report). */
const PDF = "toronto-transit-costs.pdf";
/** Where `npm run dev` has Typst write the page. */
const DEV_OUT = ".site-dev";
/** Fonts: only the vendored ones and Typst's own, so every machine renders the same. */
const FONT_ARGS = ["--ignore-system-fonts", "--font-path", "fonts"];

const TYPES: Record<string, string> = {
  ".html": "text/html; charset=utf-8",
  ".css": "text/css; charset=utf-8",
  ".svg": "image/svg+xml",
  ".pdf": "application/pdf",
};

/** The page and the PDF, rebuilt by `typst watch`, served with live reload. */
function typstSite(): Plugin {
  const children: ChildProcess[] = [];
  return {
    name: "toronto-transit-typst",
    apply: "serve",
    configureServer(server: ViteDevServer) {
      const out = resolve(ROOT, DEV_OUT);
      mkdirSync(out, { recursive: true });
      const log = server.config.logger;
      const run = (cmd: string, args: string[]) => {
        const child = spawn(cmd, args, { cwd: ROOT, stdio: ["ignore", "inherit", "inherit"] });
        child.on("exit", (code) => {
          if (code !== null && code !== 0) log.error(`${cmd} ${args[0]} exited with ${code}`);
        });
        children.push(child);
        return child;
      };
      run("typst", ["watch", ...FONT_ARGS, "--no-serve", "--features", "html", "--format", "html", REPORT, `${DEV_OUT}/index.html`]);
      run("typst", ["watch", ...FONT_ARGS, REPORT, `${DEV_OUT}/${PDF}`]);

      // The model: rerun it when its code changes (typst watch then sees the new JSON).
      let modelTimer: ReturnType<typeof setTimeout> | undefined;
      const rerunModel = () => {
        clearTimeout(modelTimer);
        modelTimer = setTimeout(() => {
          log.info("model changed: running model.py, backtest.py, hourly.py and congestion.py");
          const py = spawn("sh", ["-c", "python3 model.py > /dev/null && python3 backtest.py > /dev/null && python3 hourly.py > /dev/null && python3 congestion.py > /dev/null"], {
            cwd: ROOT,
            stdio: ["ignore", "inherit", "inherit"],
          });
          py.on("exit", (code) => code !== 0 && log.error("the model failed; the page shows the last good numbers"));
        }, 300);
      };
      const pyWatcher = watch(ROOT, (_event, file) => {
        if (["model.py", "backtest.py", "hourly.py", "congestion.py"].includes(file ?? "")) rerunModel();
      });

      // Once Typst has written the page, tell the open page to reload.
      let pageTimer: ReturnType<typeof setTimeout> | undefined;
      const pageWatcher = watch(out, (_event, file) => {
        if (file !== "index.html") return;
        clearTimeout(pageTimer);
        pageTimer = setTimeout(() => server.ws.send({ type: "custom", event: "toronto-transit:rebuilt" }), 200);
      });

      const stop = () => {
        children.forEach((c) => c.kill());
        pyWatcher.close();
        pageWatcher.close();
      };
      server.httpServer?.on("close", stop);
      process.once("exit", stop);
      for (const signal of ["SIGINT", "SIGTERM", "SIGHUP"] as const) {
        process.once(signal, () => {
          stop();
          process.exit(130);
        });
      }

      server.middlewares.use((req, res, next) => {
        const path = decodeURIComponent((req.url ?? "/").split("?")[0]);
        // The page loads main.js and style.css; in development, main.ts itself, which imports the CSS.
        if (path === "/main.js") {
          res.setHeader("content-type", "text/javascript");
          res.end('import "/site/main.ts";\n');
          return;
        }
        if (path === "/style.css") {
          res.setHeader("content-type", "text/css");
          res.end("/* loaded through main.ts in development */\n");
          return;
        }
        if (path === "/favicon.svg") {
          res.setHeader("content-type", TYPES[".svg"]);
          res.end(readFileSync(join(ROOT, "site/favicon.svg")));
          return;
        }
        const file = join(out, path === "/" ? "index.html" : path);
        if (!file.startsWith(out) || !existsSync(file) || !statSync(file).isFile()) return next();
        const type = TYPES[extname(file)] ?? "application/octet-stream";
        res.setHeader("content-type", type);
        res.setHeader("cache-control", "no-store");
        let body: string | Buffer = readFileSync(file);
        if (type.startsWith("text/html")) {
          body = body.toString().replace("</head>", '<script type="module" src="/site/dev-reload.ts"></script></head>');
        }
        res.end(body);
      });
    },
  };
}

export default defineConfig({
  root: ROOT,
  base: "./",
  publicDir: false,
  plugins: [typstSite()],
  server: {
    // On every interface, so the page can be opened from a phone on the same network.
    host: "0.0.0.0",
    port: 5173,
    watch: { ignored: [`**/${DEV_OUT}/**`, "**/_site/**", "**/sources/**"] },
  },
  preview: { host: "0.0.0.0", port: 4173 },
  build: {
    outDir: resolve(ROOT, "_site"),
    // The page and the PDF are there already, from build.sh.
    emptyOutDir: false,
    target: "es2022",
    rollupOptions: {
      input: resolve(ROOT, "site/main.ts"),
      output: {
        entryFileNames: "main.js",
        chunkFileNames: "assets/[name]-[hash].js",
        assetFileNames: (asset) =>
          asset.names.some((n) => n.endsWith(".css")) ? "style.css" : "assets/[name]-[hash][extname]",
      },
    },
  },
});
