// Vite builds the web page's script and stylesheet (main.ts, style.css) and serves the page in
// development. The page itself is built by Typst (see build.sh):
//
//   npm run build   build.sh writes index.html and the PDF into _site/, then `vite build`
//                   adds main.js and style.css beside them.
//   npm run dev     `typst watch` rebuilds the page and the PDF into .site-dev/ whenever the
//                   report or its data change; this server serves them with main.ts compiled
//                   on the fly and reloads the page after each rebuild. Editing a script in
//                   data-analysis/ reruns the analysis (run_all.py), which rewrites the JSON the report reads.

import { spawn, type ChildProcess } from "node:child_process";
import { existsSync, mkdirSync, readFileSync, statSync, watch } from "node:fs";
import { extname, join, resolve } from "node:path";
import type { ServerResponse } from "node:http";
import { createInterface } from "node:readline";
import type { Readable, Writable } from "node:stream";
import { defineConfig, type Plugin, type ViteDevServer } from "vite";

/** The repository's root, one level up: Vite serves and builds from there. */
const ROOT = resolve(import.meta.dirname, "..");
/** The report, compiled to both the page and the PDF. */
const REPORT = "report/toronto-transit-report.typ";
/** The PDF's name beside the page (PDF-NAME in the report). */
const PDF = "toronto-transit-costs.pdf";
/** Where `npm run dev` has Typst write the page. */
const DEV_OUT = ".site-dev";
/** Fonts: only the vendored ones and Typst's own, so every machine renders the same. */
const FONT_ARGS = ["--root", ".", "--ignore-system-fonts", "--font-path", "report/fonts"];

/** Typst prints this notice on every build of the page while its HTML export is experimental. It is expected, and
 * Typst has no switch to turn it off, so typstOutput() leaves it out; every other warning is shown. */
const HTML_NOTICE = "html export is under active development";
/** Colour, as in a terminal, when Vite's own output is to one. */
const TYPST_COLOR = ["--color", process.stdout.isTTY ? "always" : "never"];

/**
 * Copies a Typst process's output to `to`, minus the HTML export notice (a block of lines ending at a blank one)
 * and the screen clears of `typst watch` (which would wipe Vite's output, the server's address included). A status
 * line "compiled with warnings" whose only warning was the notice reads "compiled successfully" instead.
 */
function typstOutput(from: Readable, to: Writable) {
  const plain = (line: string) => line.replace(/\x1b\[[0-9;]*[A-Za-z]/g, "");
  let inNotice = false;
  let held: string[] = []; // a "compiled with warnings" line and the blank lines after it, until a warning shows
  let timer: ReturnType<typeof setTimeout> | undefined;
  const release = (warned: boolean) => {
    if (!held.length) return;
    if (!warned) held[0] = held[0].replace("compiled with warnings", "compiled successfully");
    to.write(held.join("\n") + "\n");
    held = [];
  };
  createInterface({ input: from, crlfDelay: Infinity }).on("line", (raw) => {
    const line = raw.replace(/\x1b\[2J|\x1b\[1;1H/g, "");
    const text = plain(line);
    clearTimeout(timer);
    if (inNotice) inNotice = text.trim() !== "";
    else if (text.includes(HTML_NOTICE)) inNotice = true;
    else if (held.length && text.trim() === "") held.push(line);
    else {
      release(/^(warning|error)/.test(text));
      if (text.includes("compiled with warnings")) held.push(line);
      else to.write(line + "\n");
    }
    // Typst writes a build's diagnostics all at once: if no warning followed the status line, there was none.
    if (held.length) timer = setTimeout(() => release(false), 150);
  });
}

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
      const typstWatch = (args: string[]) => {
        const child = spawn("typst", [...TYPST_COLOR, "watch", ...FONT_ARGS, ...args], {
          cwd: ROOT,
          stdio: ["ignore", "pipe", "pipe"],
        });
        typstOutput(child.stdout, process.stdout);
        typstOutput(child.stderr, process.stderr);
        child.on("exit", (code) => {
          if (code !== null && code !== 0) log.error(`typst watch exited with ${code}`);
        });
        children.push(child);
      };
      typstWatch(["--no-serve", "--features", "html", "--format", "html", REPORT, `${DEV_OUT}/index.html`]);
      typstWatch([REPORT, `${DEV_OUT}/${PDF}`]);

      // The analysis: rerun it when a script changes (typst watch then sees the new JSON).
      let modelTimer: ReturnType<typeof setTimeout> | undefined;
      const rerunModel = () => {
        clearTimeout(modelTimer);
        modelTimer = setTimeout(() => {
          log.info("analysis changed: running data-analysis/run_all.py");
          const py = spawn("python3", ["data-analysis/run_all.py", "--quiet"], {
            cwd: ROOT,
            stdio: ["ignore", "inherit", "inherit"],
          });
          py.on("exit", (code) => code !== 0 && log.error("the analysis failed; the page shows the last good numbers"));
        }, 300);
      };
      const pyWatcher = watch(resolve(ROOT, "data-analysis"), (_event, file) => {
        if (file?.endsWith(".py")) rerunModel();
      });

      // The other years on the usage-year slider (year-<year>.html; build.sh builds them all): compiled when the page
      // first asks for one, and again after the report or the analysis has changed (when index.html is rebuilt).
      const yearPages = new Map<string, Promise<void>>();
      const yearPage = (year: string) => {
        let done = yearPages.get(year);
        if (!done) {
          done = new Promise<void>((resolveYear, reject) => {
            const args = [...TYPST_COLOR, "compile", ...FONT_ARGS, "--input", `year=${year}`, "--features", "html",
              "--format", "html", REPORT, `${DEV_OUT}/year-${year}.html`];
            const child = spawn("typst", args, { cwd: ROOT, stdio: ["ignore", "ignore", "pipe"] });
            typstOutput(child.stderr, process.stderr);
            child.on("exit", (code) => (code === 0 ? resolveYear() : reject(new Error(`typst exited with ${code}`))));
          });
          done.catch(() => yearPages.delete(year));
          yearPages.set(year, done);
        }
        return done;
      };

      // Once Typst has written the page, tell the open page to reload.
      let pageTimer: ReturnType<typeof setTimeout> | undefined;
      const pageWatcher = watch(out, (_event, file) => {
        if (file !== "index.html") return;
        yearPages.clear();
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
        const year = /^\/year-(\d{4})\.html$/.exec(path)?.[1];
        if (year) {
          yearPage(year).then(
            () => serve(path, res, next),
            (error: Error) => {
              log.error(`year-${year}.html: ${error.message}`);
              next();
            },
          );
          return;
        }
        serve(path, res, next);
      });

      const serve = (path: string, res: ServerResponse, next: () => void) => {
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
      };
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
    watch: { ignored: [`**/${DEV_OUT}/**`, "**/_site/**", "**/sources/**", "**/data-analysis/**", "**/report/**"] },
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
