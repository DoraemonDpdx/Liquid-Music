// Draws lyrics with Better Lyrics' own renderer, @braccato/core (MIT), so its themes work as written.
// The app sends lyrics and the playback clock in, and gets seeks back.
import "@braccato/core/element";
import { injectRomanization, injectTranslation, removeRomanization, removeTranslation } from "@braccato/core";
import { compileRics } from "@braccato/rics";
import variables from "@braccato/core/styles/variables.css";
import lyricsStyle from "@braccato/core/styles/lyrics.css";
import images from "@braccato/core/styles/image-highlights.css";
import instrumental from "@braccato/core/styles/instrumental.css";

const base = document.createElement("style");
base.textContent = [variables, lyricsStyle.replace(/@import[^;]+;/, ""), images, instrumental].join("\n");
document.head.prepend(base);

const post = (message) => window.webkit?.messageHandlers.stage.postMessage(message);
const view = document.createElement("braccato-lyrics");
view.host = { getScrollElement: () => document.getElementById("tab-renderer") };
document.getElementById("blyrics-wrapper").append(view);
view.addEventListener("braccato:line-click", (event) => post({ type: "seek", time: event.detail.timeS }));
view.addEventListener("braccato:error", (event) => post({ type: "error", phase: event.detail.phase, message: String(event.detail.error) }));

let clock = { time: 0, at: 0, isPlaying: false, rate: 1 };
let songLines = [];
let extras = {};

// Translations and romanizations arrive after the lines they belong to, so they are hung on later.
const hang = () => {
  const renderer = view.renderer;
  if (!renderer) return;
  renderer.lines.forEach((line, position) => {
    const { latin, translation } = extras[songLines[position]?.index] ?? {};
    const element = line.lyricElement;
    if (element.dataset.latin !== (latin ?? "")) {
      removeRomanization(element, line);
      if (latin) injectRomanization(document, element, line, latin);
      element.dataset.latin = latin ?? "";
    }
    if (element.dataset.translation !== (translation ?? "")) {
      removeTranslation(element);
      if (translation) injectTranslation(document, element, translation);
      element.dataset.translation = translation ?? "";
    }
  });
  renderer.scheduleLyricPositionUpdate(() => true, frame);
};

const frame = () => {
  const elapsed = clock.isPlaying ? Math.min((performance.now() - clock.at) / 1000, 1) * clock.rate : 0;
  view.currentTime = clock.time + elapsed;
  if (clock.isPlaying) requestAnimationFrame(frame);
};

window.stage = {
  setTheme(source, isRics) {
    const result = isRics ? compileRics(source, { timeout: 3000 }) : { css: source, errors: [] };
    view.theme = result.css;
    // A theme can rebuild the lines.
    requestAnimationFrame(hang);
    return result.errors.map((error) => error.message);
  },
  setLyrics(lines, credits) {
    songLines = lines;
    extras = {};
    view.lyrics = lines;
    document.getElementById("credits").replaceChildren(...credits.map(({ text, url }) => {
      const entry = document.createElement(url ? "a" : "span");
      entry.textContent = text;
      if (url) {
        entry.href = url;
        entry.addEventListener("click", (event) => { event.preventDefault(); post({ type: "open", url }); });
      }
      return entry;
    }));
  },
  setExtras(value) { extras = value; hang(); },
  sync(time, isPlaying, rate) {
    const wasPlaying = clock.isPlaying;
    clock = { time, at: performance.now(), isPlaying, rate };
    view.playing = isPlaying;
    if (!isPlaying || !wasPlaying) frame();
  },
};
document.getElementById("tab-renderer").addEventListener("wheel", () => view.renderer?.noteUserScroll(), { passive: true });
post({ type: "ready" });
