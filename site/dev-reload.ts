/// <reference types="vite/client" />
// In development only (`npm run dev`; vite.config.ts adds this to the page it serves): reloads the
// page when Typst has rebuilt it, keeping the scroll position.

const SCROLL_KEY = "toronto-transit-dev-scroll";

function saveScroll(): void {
  try {
    sessionStorage.setItem(SCROLL_KEY, String(window.scrollY));
  } catch {
    // Without storage, the page reloads at its top.
  }
}

function restoreScroll(): void {
  let y: string | null = null;
  try {
    y = sessionStorage.getItem(SCROLL_KEY);
    sessionStorage.removeItem(SCROLL_KEY);
  } catch {
    return;
  }
  if (y === null) return;
  const top = Number(y);
  const scroll = () => window.scrollTo({ top, behavior: "instant" });
  if (document.readyState === "complete") requestAnimationFrame(scroll);
  else window.addEventListener("load", () => requestAnimationFrame(scroll), { once: true });
}

history.scrollRestoration = "manual";
restoreScroll();

if (import.meta.hot) {
  import.meta.hot.on("toronto-transit:rebuilt", () => {
    saveScroll();
    location.reload();
  });
  import.meta.hot.on("vite:beforeFullReload", saveScroll);
}
