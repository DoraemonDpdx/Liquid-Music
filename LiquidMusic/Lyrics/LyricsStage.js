// Generated from Tools/lyrics-stage. Contains @braccato/core and @braccato/rics, both MIT. See LiquidMusic/Licenses.txt.
(() => {
  // node_modules/@braccato/core/dist/themeSettings.js
  var keyToSettingMap = /* @__PURE__ */ new Map();
  var Setting = class {
    type;
    value;
    defaultValue;
    requiresLyricReload;
    manuallySet = false;
    constructor(type, value, defaultValue, requiresLyricReload) {
      this.type = type;
      this.value = value;
      this.defaultValue = defaultValue;
      this.requiresLyricReload = requiresLyricReload;
    }
    getNumberValue() {
      return this.value;
    }
    getBooleanValue() {
      return this.value;
    }
    getStringValue() {
      return this.value;
    }
    isManuallySet() {
      return this.manuallySet;
    }
    setManuallySet(manuallySet) {
      this.manuallySet = manuallySet;
    }
  };
  var THEME_COMMENT_PATTERN = /\/\*([\s\S]*?)\*\//g;
  var THEME_SETTING_PATTERN = /(blyrics-[\w-]+)\s*=\s*([^;]+);/g;
  function parseThemeConfig(css) {
    const config = /* @__PURE__ */ new Map();
    for (const [, comment] of css.matchAll(THEME_COMMENT_PATTERN)) {
      for (const [, key, value] of comment.matchAll(THEME_SETTING_PATTERN)) {
        config.set(key, value.trim());
      }
    }
    return config;
  }
  function registerThemeSetting(key, defaultValue, requiresLyricReload = false) {
    let type = typeof defaultValue;
    if (type !== "number" && type !== "boolean" && type !== "string") {
      throw new Error("Invalid type for theme setting");
    }
    let setting = new Setting(type, defaultValue, defaultValue, requiresLyricReload);
    keyToSettingMap.set(key, setting);
    return setting;
  }
  function setThemeSettings(map) {
    let needsLyricReload = false;
    map.forEach((value, key) => {
      let setting = keyToSettingMap.get(key);
      if (setting) {
        let lastValue = setting.value;
        if (setting.type === "number") {
          const parsed = parseFloat(value);
          if (isNaN(parsed)) {
            setting.value = setting.defaultValue;
            setting.setManuallySet(false);
          } else {
            setting.value = parsed;
            setting.setManuallySet(true);
          }
        } else if (setting.type === "boolean") {
          setting.value = value.toLowerCase() === "true";
          setting.setManuallySet(true);
        } else {
          setting.value = value;
          setting.setManuallySet(true);
        }
        if (setting.requiresLyricReload && lastValue !== setting.value) {
          needsLyricReload = true;
        }
      }
    });
    for (const [key, setting] of keyToSettingMap.entries()) {
      if (!map.has(key) && setting.value !== setting.defaultValue) {
        setting.value = setting.defaultValue;
        setting.setManuallySet(false);
        if (setting.requiresLyricReload) {
          needsLyricReload = true;
        }
      } else if (!map.has(key)) {
        setting.setManuallySet(false);
      }
    }
    return needsLyricReload;
  }
  function lyricBuildSettingsKey() {
    const values = [];
    for (const [key, setting] of keyToSettingMap) {
      if (setting.requiresLyricReload)
        values.push(`${key}=${String(setting.value)}`);
    }
    return values.join(";");
  }

  // node_modules/@braccato/core/dist/imageHighlights.js
  var imageHighlights = registerThemeSetting("blyrics-image-highlights", false, true);
  function imageURL(value) {
    const match = /^url\(\s*(?:"([^"]*)"|'([^']*)'|([^\s'"()]+))\s*\)$/i.exec(value.trim());
    return match ? match[1] ?? match[2] ?? match[3] : null;
  }
  function refreshInstrumentalImages(container, view2) {
    if (!container || !imageHighlights.getBooleanValue())
      return;
    for (const svg of container.querySelectorAll(".blyrics--instrumental-icon")) {
      const image = svg.querySelector(".blyrics-instrumental-image");
      if (!image)
        continue;
      const source = imageURL(view2.getComputedStyle(svg).getPropertyValue("--blyrics-highlight-image"));
      if (source === image.getAttribute("href"))
        continue;
      svg.removeAttribute("data-image-ready");
      image.onload = () => {
        if (image.getAttribute("href") === source)
          svg.setAttribute("data-image-ready", "");
      };
      image.onerror = () => svg.removeAttribute("data-image-ready");
      if (source)
        image.setAttribute("href", source);
      else
        image.removeAttribute("href");
    }
  }

  // node_modules/@braccato/core/dist/constants.js
  var LYRICS_CLASS = "blyrics-container";
  var LINE_CLASS = "blyrics--line";
  var WORD_CLASS = "blyrics--word";
  var LETTER_CLASS = "blyrics--letter";
  var FOOTER_CLASS = "blyrics-footer";
  var CREDITS_CLASS = "blyrics-credits";
  var CREDITS_TEXT_CLASS = "blyrics-credits__text";
  var CREDITS_NAMES_CLASS = "blyrics-credits__names";
  var CURRENT_LYRICS_CLASS = "blyrics--active";
  var ANIMATING_CLASS = "blyrics--animating";
  var PAUSED_CLASS = "blyrics--paused";
  var ZERO_DURATION_ANIMATION_CLASS = "blyrics-zero-dur-animate";
  var USER_SCROLLING_CLASS = "blyrics-user-scrolling";
  var WORD_STATE_ATTR = "data-word-state";
  var WORD_STATE_UPCOMING = "upcoming";
  var WORD_STATE_ACTIVE = "active";
  var WORD_STATE_PAST = "past";
  var BACKGROUND_LYRIC_CLASS = "blyrics-background-lyric";
  var EXPLICIT_WORD_CLASS = "blyrics-explicit";
  var RTL_CLASS = "blyrics-rtl";
  var TRANSLATED_LYRICS_CLASS = "blyrics--translated";
  var ROMANIZED_LYRICS_CLASS = "blyrics--romanized";
  var CONTENT_LINE_CLASS = "blyrics-content-line";
  var LINE_MAIN_CLASS = "blyrics-line-main";
  var BACKGROUND_LINE_CLASS = "blyrics-background-line";
  var WORD_GROUP_CLASS = "blyrics-word-group";
  var LONG_WORD_GROUP_CLASS = "blyrics-word-group-long";
  var WORD_HIGHLIGHT_CLASS = "blyrics-word-highlight";
  var WORD_HIGHLIGHT_LETTERED_CLASS = "blyrics-word-highlight--lettered";
  var WORD_HIGHLIGHT_SWEEP_CLASS = "blyrics-word-highlight--sweep";
  var WORD_HIGHLIGHT_CONTEXT_CLASS = "blyrics-word-highlight--context";
  var SWEEP_CELL_CLASS = "blyrics-sweep-cell";
  var SWEEP_CONTEXT_CLASS = "blyrics-sweep-context";
  var SWEEP_WINDOW_CLASS = "blyrics-sweep-window";
  var SWEEP_CLONE_CLASS = "blyrics-sweep-clone";
  var SWEEP_TARGET_CLASS = "blyrics-sweep-target";
  var SWEEP_MASK_CLASS = "blyrics-sweep-mask";
  var SWEEP_TEXT_CLASS = "blyrics-sweep-text";
  var HIGHLIGHT_RUN_CLASS = "blyrics-highlight-run";
  var LINE_SYNCED_WORD_CLASS = "blyrics-line-synced-word";
  var BIDI_RUN_CLASS = "blyrics-bidi-run";
  var BIDI_SENSITIVE_CLASS = "blyrics-bidi-sensitive";
  var CUSTOM_THEME_STYLE_ID = "blyrics-custom-style";

  // node_modules/@braccato/core/dist/engine/wavePool.js
  var waveAnimationPools = /* @__PURE__ */ new WeakMap();
  var pooledWaveKeyframeSignatures = /* @__PURE__ */ new WeakMap();
  function acquireWaveAnimation(engine, letterElement, keyframes, keyframeSignature, timing) {
    const pool = engine.waveAnimationPool;
    const pooled = pool[pool.length - 1];
    const effect = pooled?.effect;
    if (pooled && effect && typeof effect.setKeyframes === "function") {
      pool.pop();
      effect.target = letterElement;
      if (pooledWaveKeyframeSignatures.get(pooled) !== keyframeSignature) {
        effect.setKeyframes(keyframes);
        pooledWaveKeyframeSignatures.set(pooled, keyframeSignature);
      }
      effect.updateTiming(timing);
      pooled.play();
      return pooled;
    }
    const animation = letterElement.animate(keyframes, timing);
    waveAnimationPools.set(animation, pool);
    pooledWaveKeyframeSignatures.set(animation, keyframeSignature);
    return animation;
  }

  // node_modules/@braccato/core/dist/engine/lineAnimationState.js
  function releasePart(part) {
    resetPartAnimations(part);
    togglePartClass(part, PAUSED_CLASS, false);
    togglePartClass(part, ANIMATING_CLASS, false);
    part.wordState = WORD_STATE_UPCOMING;
    part.lyricElement.setAttribute(WORD_STATE_ATTR, WORD_STATE_UPCOMING);
    part.highlightElement.setAttribute(WORD_STATE_ATTR, WORD_STATE_UPCOMING);
  }
  function resetPartAnimations(part) {
    for (const animation of part.animations) {
      animation.cancel();
      const pool = waveAnimationPools.get(animation);
      if (pool)
        pool.push(animation);
    }
    part.animations = [];
  }
  function resetLineAnimations(lineData) {
    resetPartAnimations(lineData);
    for (const part of lineData.parts)
      resetPartAnimations(part);
  }
  function hasLineAnimations(lineData) {
    return lineData.animations.length > 0 || lineData.parts.some((part) => part.animations.length > 0);
  }
  function markLineAnimationsStopped(lineData) {
    lineData.isAnimating = false;
    lineData.isAnimationPlayStatePlaying = false;
    lineData.accumulatedOffsetMs = 0;
  }
  function resetLineAnimationState(lineData) {
    resetLineAnimations(lineData);
    markLineAnimationsStopped(lineData);
  }
  function togglePartClass(part, className, force) {
    part.lyricElement.classList.toggle(className, force);
    if ("highlightElement" in part) {
      part.highlightElement.classList.toggle(className, force);
    }
  }
  function setAnimationsPlayState(lineData, isPlaying) {
    const children = [lineData, ...lineData.parts];
    for (const part of children) {
      togglePartClass(part, PAUSED_CLASS, !isPlaying);
      for (const animation of part.animations) {
        if (isPlaying) {
          animation.play();
        } else {
          animation.pause();
        }
      }
    }
  }
  function clearLineStateClasses(lineData) {
    lineData.lyricElement.classList.remove(ANIMATING_CLASS);
    for (const part of [lineData, ...lineData.parts]) {
      togglePartClass(part, PAUSED_CLASS, false);
    }
  }
  function updateWordStates(lineData, currentTime) {
    const parts = lineData.parts;
    const lineEndTime = lineData.time + lineData.duration;
    for (let i = 0; i < parts.length; i++) {
      const part = parts[i];
      const endTime = part.duration > 0 ? part.time + part.duration : parts[i + 1]?.time ?? lineEndTime;
      let state = WORD_STATE_PAST;
      if (currentTime < part.time) {
        state = WORD_STATE_UPCOMING;
      } else if (currentTime < endTime) {
        state = WORD_STATE_ACTIVE;
      }
      if (part.wordState === state)
        continue;
      part.wordState = state;
      part.lyricElement.setAttribute(WORD_STATE_ATTR, state);
      part.highlightElement.setAttribute(WORD_STATE_ATTR, state);
    }
  }

  // node_modules/@braccato/core/dist/language.js
  function normalizeLanguage(language) {
    if (!language || language === "auto" || language === "und")
      return "";
    try {
      return Intl.getCanonicalLocales(language.trim().replaceAll("_", "-"))[0] ?? "";
    } catch {
      return "";
    }
  }
  function detectCjkLanguage(text) {
    if (/[\p{Script=Hiragana}\p{Script=Katakana}]/u.test(text))
      return "ja";
    if (new RegExp("\\p{Script=Hangul}", "u").test(text))
      return "ko";
    return null;
  }
  function isCjkLanguage(language) {
    return /^(ja|ko|zh|yue)(-|$)|-(Hans|Hant)(-|$)/i.test(language);
  }
  function resolveLyricLanguages(lyrics, sourceLanguage) {
    const language = normalizeLanguage(sourceLanguage);
    const hints = lyrics.map((line) => line.isInstrumental ? null : detectCjkLanguage(line.words));
    const songHints = new Set(hints.filter((hint) => hint !== null));
    const songHint = songHints.size === 1 ? [...songHints][0] : "";
    const fallback = isCjkLanguage(language) ? language : songHint || language;
    return lyrics.map((line, index) => {
      if (line.isInstrumental)
        return "";
      const hint = hints[index];
      if (hint && fallback.split("-")[0] !== hint)
        return hint;
      if (new RegExp("\\p{Script=Han}", "u").test(line.words) && !isCjkLanguage(fallback))
        return "";
      return fallback;
    });
  }
  function applyLyricLanguage(element, language) {
    const normalized = normalizeLanguage(language);
    element.lang = normalized;
    const romanization = element.querySelector(`.${ROMANIZED_LYRICS_CLASS}`);
    if (romanization)
      romanization.lang = `${normalized ? new Intl.Locale(normalized).language : "und"}-Latn`;
  }

  // node_modules/@braccato/core/dist/letters.js
  var graphemeSegmenter = new Intl.Segmenter(void 0, { granularity: "grapheme" });
  var CONJUNCT_VIRAMA_REGEX = /(?:[\u{94D}\u{9CD}\u{A4D}\u{ACD}\u{B4D}\u{C4D}\u{CCD}\u{D4D}\u{1039}\u{17D2}\u{1A60}\u{1B44}\u{1BAB}\u{2D7F}\u{A9C0}\u{AAF6}\u{10A3F}\u{11046}\u{1107F}\u{110B9}\u{11133}\u{111C0}\u{11235}\u{1134D}\u{113D0}\u{11442}\u{114C2}\u{115BF}\u{1163F}\u{116B6}\u{11839}\u{1193E}\u{119E0}\u{11A47}\u{11A99}\u{11C3F}\u{11D45}\u{11D97}\u{11F42}]\u200D?|\u200D\u0DCA|\u0DCA\u200D)$/u;
  var LETTER_START_REGEX = new RegExp("^\\p{L}", "u");
  var MARK_START_REGEX = new RegExp("^\\p{M}", "u");
  var joinsTamilLigature = (previous, next) => previous.endsWith("க்") && next.startsWith("ஷ") || previous.endsWith("ஸ்") && next.startsWith("ரீ");
  function letterClusters(text) {
    return joinLetterSegments(Array.from(graphemeSegmenter.segment(text), ({ segment }) => segment));
  }
  function joinLetterSegments(segments) {
    const clusters = [];
    let previous = "";
    for (const segment of segments) {
      const joins = clusters.length > 0 && (MARK_START_REGEX.test(segment) || LETTER_START_REGEX.test(segment) && (CONJUNCT_VIRAMA_REGEX.test(previous) || joinsTamilLigature(previous, segment)));
      if (joins)
        clusters[clusters.length - 1] += segment;
      else
        clusters.push(segment);
      previous = segment;
    }
    return clusters;
  }

  // node_modules/@braccato/core/dist/seek.js
  function getSeekTimeFromClick(event, lyricElement) {
    const target = event.target;
    const container = lyricElement.closest(`.${LYRICS_CLASS}`);
    const isRichsync = container?.dataset.sync === "richsync";
    if (!isRichsync || !event.altKey) {
      return parseFloat(lyricElement.dataset.time || "0");
    }
    let wordElement = target.closest(`.${WORD_CLASS}`);
    if (!wordElement) {
      const words = lyricElement.querySelectorAll(`.${WORD_CLASS}`);
      let closestDist = Infinity;
      words.forEach((word) => {
        const rect = word.getBoundingClientRect();
        const centerX = rect.left + rect.width / 2;
        const centerY = rect.top + rect.height / 2;
        const dist = Math.hypot(event.clientX - centerX, event.clientY - centerY);
        if (dist < closestDist) {
          closestDist = dist;
          wordElement = word;
        }
      });
    }
    if (!wordElement)
      return null;
    return parseFloat(wordElement.dataset.time || "0");
  }

  // node_modules/@braccato/core/dist/text.js
  var testRtl = (text) => /[\p{Script=Arabic}\p{Script=Hebrew}\p{Script=Syriac}\p{Script=Thaana}\p{Script=Nko}\p{Script=Adlam}\p{Script=Mandaic}\p{Script=Hanifi_Rohingya}\p{Script=Samaritan}\p{Script=Yezidi}\p{Script=Mende_Kikakui}\p{Script=Old_Hungarian}]/u.test(text);
  var testJoiningScript = (text) => /[\p{Script_Extensions=Arabic}\p{Script_Extensions=Syriac}\p{Script_Extensions=Nko}\p{Script_Extensions=Mongolian}\p{Script_Extensions=Adlam}\p{Script_Extensions=Mandaic}\p{Script_Extensions=Hanifi_Rohingya}]/u.test(text);
  var SCRIPT_TO_LANG = [
    [new RegExp("\\p{Script=Hiragana}|\\p{Script=Katakana}", "u"), "ja"],
    [new RegExp("\\p{Script=Hangul}", "u"), "ko"],
    [new RegExp("\\p{Script=Han}", "u"), "zh"],
    [new RegExp("\\p{Script=Cyrillic}", "u"), "ru"],
    [new RegExp("\\p{Script=Devanagari}", "u"), "hi"],
    [new RegExp("\\p{Script=Arabic}", "u"), "ar"],
    [new RegExp("\\p{Script=Thai}", "u"), "th"],
    [new RegExp("\\p{Script=Greek}", "u"), "el"],
    [new RegExp("\\p{Script=Hebrew}", "u"), "he"],
    [new RegExp("\\p{Script=Bengali}", "u"), "bn"],
    [new RegExp("\\p{Script=Tamil}", "u"), "ta"],
    [new RegExp("\\p{Script=Telugu}", "u"), "te"],
    [new RegExp("\\p{Script=Malayalam}", "u"), "ml"],
    [new RegExp("\\p{Script=Kannada}", "u"), "kn"],
    [new RegExp("\\p{Script=Gujarati}", "u"), "gu"],
    [new RegExp("\\p{Script=Gurmukhi}", "u"), "pa"],
    [new RegExp("\\p{Script=Sinhala}", "u"), "si"],
    [new RegExp("\\p{Script=Myanmar}", "u"), "my"],
    [new RegExp("\\p{Script=Georgian}", "u"), "ka"],
    [new RegExp("\\p{Script=Khmer}", "u"), "km"],
    [new RegExp("\\p{Script=Lao}", "u"), "lo"]
  ];
  var comparable = (text) => text.toLowerCase().replaceAll(new RegExp("\\p{P}", "gu"), "").trim();
  var isSameText = (a, b2) => comparable(a) === comparable(b2);

  // node_modules/@braccato/core/dist/inject.js
  var disableRichsync = registerThemeSetting("blyrics-disable-richsync", false, true);
  var lineSyncedAnimationDelay = registerThemeSetting("blyrics-line-synced-animation-delay", 50, true);
  var longWordThreshold = registerThemeSetting("blyrics-long-word-threshold", 1500, true);
  var longWordWrapThreshold = registerThemeSetting("blyrics-long-word-wrap-threshold", 10, true);
  var letterWave = registerThemeSetting("blyrics-letter-wave", true, true);
  var hideCredits = registerThemeSetting("blyrics-hide-credits", false, true);
  var LTR_SCRIPT_REGEX = /[\p{Script=Latin}\p{Script=Greek}\p{Script=Cyrillic}\p{Script=Han}\p{Script=Hangul}\p{Script=Hiragana}\p{Script=Katakana}]/u;
  var SPACE_REGEX = /^\s+$/u;
  function findNearestAgent(lyrics, fromIndex) {
    for (let i = fromIndex + 1; i < lyrics.length; i++) {
      if (!lyrics[i].isInstrumental && lyrics[i].agent) {
        return lyrics[i].agent;
      }
    }
    for (let i = fromIndex - 1; i >= 0; i--) {
      if (!lyrics[i].isInstrumental && lyrics[i].agent) {
        return lyrics[i].agent;
      }
    }
    return void 0;
  }
  function isNearestLyricRtl(lyrics, fromIndex) {
    for (let i = fromIndex + 1; i < lyrics.length; i++) {
      if (!lyrics[i].isInstrumental && lyrics[i].words?.trim()) {
        return testRtl(lyrics[i].words);
      }
    }
    for (let i = fromIndex - 1; i >= 0; i--) {
      if (!lyrics[i].isInstrumental && lyrics[i].words?.trim()) {
        return testRtl(lyrics[i].words);
      }
    }
    return false;
  }
  function deriveSyncType(lyrics) {
    const hasTimedParts = !disableRichsync.getBooleanValue() && lyrics.some((item) => !item.isInstrumental && item.parts?.some((part) => part.durationMs !== 0) === true);
    if (hasTimedParts)
      return "richsync";
    return lyrics.every((item) => item.startTimeMs === 0) ? "none" : "synced";
  }
  function newPartData(part, span, highlight, wobbleElements, letterElements, highlightLetterElements, sweep) {
    return {
      time: part.startTimeMs / 1e3,
      duration: part.durationMs / 1e3,
      lyricElement: span,
      highlightElement: highlight,
      sweep,
      sweepContext: highlight.classList.contains(WORD_HIGHLIGHT_CONTEXT_CLASS) ? {} : void 0,
      letterElements,
      highlightLetterElements,
      wobbleElements,
      animations: [],
      wordState: WORD_STATE_UPCOMING
    };
  }
  function newLineData(lyricElement, startTimeMs, durationMs) {
    return {
      lyricElement,
      time: startTimeMs / 1e3,
      duration: durationMs / 1e3,
      parts: [],
      isScrolled: false,
      isAnimationPlayStatePlaying: false,
      accumulatedOffsetMs: 0,
      isAnimating: false,
      lastAnimSetupAt: 0,
      isSelected: false,
      height: -1,
      position: -1,
      decorations: /* @__PURE__ */ new Map(),
      animations: []
    };
  }
  function detectDirection(text) {
    for (const char of text) {
      if (testRtl(char))
        return "rtl";
      if (LTR_SCRIPT_REGEX.test(char))
        return "ltr";
    }
    return "auto";
  }
  function applyDirection(element, text) {
    const direction = detectDirection(text);
    element.dir = "auto";
    if (direction === "rtl") {
      element.classList.add(RTL_CLASS);
      element.dataset.direction = "rtl";
    } else if (direction === "ltr") {
      element.dataset.direction = "ltr";
    }
  }
  function applyBidiSensitivity(element, text) {
    if (testRtl(text)) {
      element.classList.add(BIDI_SENSITIVE_CLASS);
    }
  }
  function splitPartIntoTokens(part) {
    const chunks = part.words.match(/\s+|\S+/gu) ?? [];
    if (chunks.length === 0)
      return [];
    const tokens = [];
    let spaceChars = 0;
    for (const chunk of chunks) {
      if (SPACE_REGEX.test(chunk)) {
        tokens.push({ kind: "space", text: chunk });
        spaceChars += chunk.length;
        continue;
      }
      tokens.push({
        kind: "part",
        text: chunk,
        part: {
          words: chunk,
          isBackground: part.isBackground,
          backgroundGroup: part.backgroundGroup,
          explicit: part.explicit
        }
      });
    }
    const nonWhiteSpaceChars = part.words.length - spaceChars;
    let cursor = 0;
    return tokens.map((t) => {
      if (t.kind === "part") {
        const startTimeMs = part.startTimeMs + Math.round(part.durationMs * cursor / nonWhiteSpaceChars);
        const endTimeMs = part.startTimeMs + Math.round(part.durationMs * (cursor + t.text.length) / nonWhiteSpaceChars);
        cursor += t.text.length;
        return {
          ...t,
          part: {
            ...t.part,
            startTimeMs,
            durationMs: endTimeMs - startTimeMs
          }
        };
      }
      return t;
    });
  }
  function normalizeParts(parts) {
    return parts.flatMap(splitPartIntoTokens);
  }
  function groupTokensByWord(tokens, splitBackgroundGroups) {
    const groups = [];
    let current = null;
    const flush = () => {
      if (current && current.tokens.length > 0) {
        groups.push(current);
      }
      current = null;
    };
    for (const token of tokens) {
      if (token.kind === "space") {
        flush();
        groups.push(token);
        continue;
      }
      const isBackground = token.part?.isBackground === true;
      const backgroundGroup = splitBackgroundGroups ? token.part?.backgroundGroup : void 0;
      if (!current || current.isBackground !== isBackground || current.backgroundGroup !== backgroundGroup) {
        flush();
        current = { text: "", isBackground, backgroundGroup, tokens: [] };
      }
      current.text += token.text;
      current.tokens.push(token);
    }
    flush();
    return groups;
  }
  function appendLongWordBreaks(doc, span, clusters, threshold) {
    if (clusters.length <= threshold) {
      span.textContent = clusters.join("");
      return false;
    }
    for (let i = 0; i < clusters.length; i += threshold) {
      span.appendChild(doc.createTextNode(clusters.slice(i, i + threshold).join("")));
      if (i + threshold < clusters.length) {
        span.appendChild(doc.createElement("wbr"));
      }
    }
    return true;
  }
  function appendLetters(doc, wordElement, chars) {
    wordElement.style.setProperty("--letters", String(chars.length));
    return chars.map((char) => {
      const letter = doc.createElement("span");
      letter.classList.add(LETTER_CLASS);
      letter.textContent = char;
      wordElement.appendChild(letter);
      return letter;
    });
  }
  function fillWordText(doc, host, clusters, wrapThreshold, perLetter, preserveJoining) {
    if (perLetter)
      return appendLetters(doc, host, clusters);
    if (preserveJoining)
      host.textContent = clusters.join("");
    else
      appendLongWordBreaks(doc, host, clusters, wrapThreshold);
    return void 0;
  }
  function createSweepCell(doc, host, fill) {
    const mask = doc.createElement("span");
    mask.classList.add(SWEEP_MASK_CLASS);
    const text = doc.createElement("span");
    text.classList.add(SWEEP_TEXT_CLASS);
    mask.appendChild(text);
    const letters = fill(text);
    host.classList.add(SWEEP_CELL_CLASS);
    host.appendChild(mask);
    return { mask, text, letters };
  }
  function createLetterSweepCells(doc, letters) {
    return letters.map((letter) => {
      const text = letter.textContent ?? "";
      letter.textContent = "";
      return createSweepCell(doc, letter, (into) => {
        into.appendChild(doc.createTextNode(text));
        return void 0;
      });
    });
  }
  function createTimedWordSpan(doc, part, wrapThreshold, perLetter, preserveJoining, atomic) {
    const span = doc.createElement("span");
    const highlight = doc.createElement("span");
    highlight.classList.add(WORD_HIGHLIGHT_CLASS);
    let sweep;
    let letters;
    let highlightLetters;
    const clusters = perLetter || !preserveJoining && part.words.length > wrapThreshold ? letterClusters(part.words) : [part.words];
    for (const wordElement of [span, highlight]) {
      wordElement.classList.add(WORD_CLASS);
      wordElement.dir = "auto";
      if (part.durationMs === 0) {
        wordElement.classList.add(ZERO_DURATION_ANIMATION_CLASS);
        wordElement.classList.add(LINE_SYNCED_WORD_CLASS);
      }
      if (testRtl(part.words))
        wordElement.classList.add(RTL_CLASS);
      if (part.durationMs > longWordThreshold.getNumberValue())
        wordElement.dataset.longWord = "true";
      if (part.isBackground)
        wordElement.classList.add(BACKGROUND_LYRIC_CLASS);
      if (part.explicit)
        wordElement.classList.add(EXPLICIT_WORD_CLASS);
      if (perLetter) {
        wordElement.classList.add("blyrics-word--lettered");
        if (wordElement === highlight)
          wordElement.classList.add(WORD_HIGHLIGHT_LETTERED_CLASS);
      }
      if (wordElement === highlight && atomic) {
        const cell = createSweepCell(doc, highlight, (into) => fillWordText(doc, into, clusters, wrapThreshold, perLetter, preserveJoining));
        sweep = [cell];
        highlightLetters = cell.letters;
      } else {
        const collected = fillWordText(doc, wordElement, clusters, wrapThreshold, perLetter, preserveJoining);
        if (wordElement === span)
          letters = collected;
        else
          highlightLetters = collected;
        if (wordElement === highlight && collected)
          sweep = createLetterSweepCells(doc, collected);
      }
      if (wordElement === highlight && sweep)
        highlight.classList.add(WORD_HIGHLIGHT_SWEEP_CLASS);
      else if (wordElement === highlight)
        highlight.classList.add(WORD_HIGHLIGHT_CONTEXT_CLASS);
      wordElement.dataset.time = String(part.startTimeMs / 1e3);
      wordElement.dataset.duration = String(part.durationMs / 1e3);
      wordElement.dataset.content = part.words;
      wordElement.setAttribute(WORD_STATE_ATTR, WORD_STATE_UPCOMING);
      wordElement.style.setProperty("--blyrics-duration", part.durationMs + "ms");
    }
    return { span, highlight, letters, highlightLetters, sweep };
  }
  function createWordGroup(doc, group, lineData, wordsFlowInline) {
    const wrapThreshold = Math.max(1, longWordWrapThreshold.getNumberValue());
    const mixedDirection = testRtl(group.text) && [...group.text].some((char) => /[\p{Letter}\p{Number}]/u.test(char) && !testRtl(char));
    const preserveJoining = testJoiningScript(group.text);
    const perLetter = letterWave.getBooleanValue() && !preserveJoining && !mixedDirection;
    const isLongGroup = group.text.length > wrapThreshold * 2 && letterClusters(group.text).length > wrapThreshold * 2;
    const lyricGroup = doc.createElement("span");
    const highlightGroup = doc.createElement("span");
    const atomic = !wordsFlowInline && !isLongGroup;
    for (const groupElement of [lyricGroup, highlightGroup]) {
      groupElement.classList.add(WORD_GROUP_CLASS);
      groupElement.dir = "auto";
      groupElement.dataset.content = group.text;
      if (isLongGroup) {
        groupElement.classList.add(LONG_WORD_GROUP_CLASS);
      }
      if (group.isBackground) {
        groupElement.classList.add(BACKGROUND_LYRIC_CLASS);
      }
    }
    for (const token of group.tokens) {
      if (token.kind === "space")
        continue;
      const { span, highlight, letters, highlightLetters, sweep } = createTimedWordSpan(doc, token.part, wrapThreshold, perLetter, preserveJoining, atomic);
      const wobbleElements = lyricGroup.childNodes.length === 0 ? [lyricGroup, highlightGroup] : [];
      lineData.parts.push(newPartData(token.part, span, highlight, wobbleElements, letters, highlightLetters, sweep));
      lyricGroup.appendChild(span);
      highlightGroup.appendChild(highlight);
    }
    return { lyricGroup, highlightGroup };
  }
  function createContentLine(doc, className, text) {
    const line = doc.createElement("div");
    line.classList.add(className);
    applyDirection(line, text);
    applyBidiSensitivity(line, text);
    return line;
  }
  function createBidiRun(doc, text) {
    const run = doc.createElement("span");
    run.classList.add(BIDI_RUN_CLASS);
    applyDirection(run, text);
    return run;
  }
  function createHighlightRun(doc, text) {
    const run = createBidiRun(doc, text);
    run.classList.add(HIGHLIGHT_RUN_CLASS);
    run.setAttribute("aria-hidden", "true");
    return run;
  }
  function createSpaceNode(doc, text, isBackground) {
    if (!isBackground)
      return doc.createTextNode(text);
    const span = doc.createElement("span");
    span.classList.add(BACKGROUND_LYRIC_CLASS);
    span.textContent = text;
    return span;
  }
  function createLyricsLine(doc, parts, line, lyricElement, options = { splitBackgroundLine: true }) {
    const lineText = parts.map((part) => part.words).join("");
    const mainText = options.splitBackgroundLine ? parts.filter((part) => part.isBackground !== true).map((part) => part.words).join("") : lineText;
    const backgroundTextOf = (group) => parts.filter((part) => part.isBackground === true && (part.backgroundGroup ?? 0) === group).map((part) => part.words).join("");
    const main = createContentLine(doc, LINE_MAIN_CLASS, mainText);
    const mainRun = createBidiRun(doc, mainText);
    const mainHighlightRun = createHighlightRun(doc, mainText);
    const groupedTokens = groupTokensByWord(normalizeParts(parts), options.splitBackgroundLine);
    const backgroundRows = /* @__PURE__ */ new Map();
    const backgroundRowOf = (group) => {
      let row = backgroundRows.get(group);
      if (!row) {
        const text = backgroundTextOf(group);
        row = {
          line: createContentLine(doc, BACKGROUND_LINE_CLASS, text),
          run: createBidiRun(doc, text),
          highlightRun: createHighlightRun(doc, text),
          used: false
        };
        row.line.appendChild(row.highlightRun);
        row.line.appendChild(row.run);
        backgroundRows.set(group, row);
      }
      return row;
    };
    backgroundRowOf(0);
    let pendingForegroundSpace = "";
    let pendingBackgroundSpace = "";
    main.appendChild(mainHighlightRun);
    main.appendChild(mainRun);
    for (const item of groupedTokens) {
      if ("kind" in item) {
        pendingForegroundSpace += item.text;
        pendingBackgroundSpace += item.text;
      } else {
        const shouldUseBackgroundLine = options.splitBackgroundLine && item.isBackground;
        const backgroundRow = shouldUseBackgroundLine ? backgroundRowOf(item.backgroundGroup ?? 0) : null;
        const target = backgroundRow ? backgroundRow.run : mainRun;
        const highlightRun = backgroundRow ? backgroundRow.highlightRun : mainHighlightRun;
        const pendingSpace = shouldUseBackgroundLine ? pendingBackgroundSpace : pendingForegroundSpace;
        if (target.childNodes.length > 0 && pendingSpace.length > 0) {
          target.appendChild(createSpaceNode(doc, pendingSpace, shouldUseBackgroundLine));
          highlightRun.appendChild(createSpaceNode(doc, pendingSpace, shouldUseBackgroundLine));
        }
        const contentLine = backgroundRow ? backgroundRow.line : main;
        const { lyricGroup, highlightGroup } = createWordGroup(doc, item, line, contentLine.classList.contains(BIDI_SENSITIVE_CLASS));
        target.appendChild(lyricGroup);
        highlightRun.appendChild(highlightGroup);
        if (backgroundRow) {
          backgroundRow.used = true;
          pendingBackgroundSpace = "";
        } else {
          pendingForegroundSpace = "";
        }
      }
    }
    const usedBackgroundRows = [...backgroundRows].filter(([, row]) => row.used).sort(([a], [b2]) => a - b2).map(([, row]) => row);
    lyricElement.appendChild(main);
    for (const row of usedBackgroundRows)
      lyricElement.appendChild(row.line);
    return main;
  }
  function buildLineSyncedParts(item) {
    const parts = [];
    const tokens = item.words.match(/\s+|\S+/gu) ?? [];
    let wordIndex = 0;
    for (const token of tokens) {
      const isSpace = SPACE_REGEX.test(token);
      const startTimeMs = item.startTimeMs + wordIndex * lineSyncedAnimationDelay.getNumberValue();
      parts.push({
        startTimeMs,
        words: token,
        durationMs: 0
      });
      if (!isSpace) {
        wordIndex += 1;
      }
    }
    return parts;
  }
  function addSeekHandler(seek, lyricElement, allZero) {
    if (allZero) {
      lyricElement.style.cursor = "unset";
      return;
    }
    lyricElement.addEventListener("click", (event) => {
      const seekTime = getSeekTimeFromClick(event, lyricElement);
      if (seekTime === null)
        return;
      seek(seekTime);
    });
  }
  function repeatsLine(lyricElement, text) {
    const mainRun = [
      ...lyricElement.querySelector(`:scope > .${LINE_MAIN_CLASS}`)?.querySelectorAll(`:scope > .${BIDI_RUN_CLASS}`) ?? []
    ].find((run) => !run.classList.contains(HIGHLIGHT_RUN_CLASS));
    return mainRun?.textContent != null && isSameText(mainRun.textContent, text);
  }
  var decorationSources = /* @__PURE__ */ new WeakMap();
  function rearmLineAnimations(lineData) {
    lineData.isAnimating = false;
  }
  function removeDecoration(lineData, decoration) {
    lineData.parts = lineData.parts.filter((part) => {
      if (!decoration.contains(part.lyricElement))
        return true;
      releasePart(part);
      return false;
    });
    decoration.remove();
  }
  function removeRomanization(lyricElement, lineData) {
    const existing = lyricElement.querySelector(`:scope > .${ROMANIZED_LYRICS_CLASS}`);
    if (existing === null)
      return false;
    removeDecoration(lineData, existing);
    return true;
  }
  function removeTranslation(lyricElement) {
    const existing = lyricElement.querySelector(`:scope > .${TRANSLATED_LYRICS_CLASS}`);
    if (existing === null)
      return false;
    existing.remove();
    return true;
  }
  function moveDecorations(from, to) {
    const decorations = Array.from(from.lyricElement.childNodes).filter((node) => node.classList?.contains(ROMANIZED_LYRICS_CLASS) === true || node.classList?.contains(TRANSLATED_LYRICS_CLASS) === true);
    for (const decoration of decorations) {
      from.parts = from.parts.filter((part) => {
        if (!decoration.contains(part.lyricElement))
          return true;
        releasePart(part);
        to.parts.push(part);
        return false;
      });
      to.lyricElement.appendChild(decoration);
    }
  }
  function injectRomanization(doc, lyricElement, lineData, text, timedRomanization = null) {
    const source = JSON.stringify([text, timedRomanization ?? null]);
    const existing = lyricElement.querySelector(`:scope > .${ROMANIZED_LYRICS_CLASS}`);
    if (existing !== null) {
      if (decorationSources.get(existing) === source)
        return;
      removeDecoration(lineData, existing);
    }
    if (repeatsLine(lyricElement, text))
      return;
    const romanizedLine = doc.createElement("div");
    romanizedLine.classList.add(ROMANIZED_LYRICS_CLASS, CONTENT_LINE_CLASS);
    romanizedLine.dir = "auto";
    const language = normalizeLanguage(lyricElement.lang);
    romanizedLine.lang = `${language ? new Intl.Locale(language).language : "und"}-Latn`;
    applyDirection(romanizedLine, text);
    if (timedRomanization && timedRomanization.length > 0 && !disableRichsync.getBooleanValue()) {
      createLyricsLine(doc, timedRomanization, lineData, romanizedLine, { splitBackgroundLine: false });
      rearmLineAnimations(lineData);
    } else {
      romanizedLine.textContent = text;
    }
    decorationSources.set(romanizedLine, source);
    const translation = lyricElement.querySelector(`.${TRANSLATED_LYRICS_CLASS}`);
    lyricElement.insertBefore(romanizedLine, translation);
  }
  function injectTranslation(doc, lyricElement, text, language) {
    const source = JSON.stringify([text, normalizeLanguage(language)]);
    const existing = lyricElement.querySelector(`:scope > .${TRANSLATED_LYRICS_CLASS}`);
    if (existing !== null) {
      if (decorationSources.get(existing) === source)
        return;
      existing.remove();
    }
    if (repeatsLine(lyricElement, text))
      return;
    const translatedLine = doc.createElement("div");
    translatedLine.classList.add(TRANSLATED_LYRICS_CLASS, CONTENT_LINE_CLASS);
    translatedLine.dir = "auto";
    translatedLine.lang = normalizeLanguage(language);
    applyDirection(translatedLine, text);
    translatedLine.textContent = text;
    decorationSources.set(translatedLine, source);
    lyricElement.appendChild(translatedLine);
  }

  // node_modules/@braccato/core/dist/util.js
  function clamp(value, min, max) {
    return Math.max(min, Math.min(max, value));
  }
  function positiveModulo(value, divisor) {
    return (value % divisor + divisor) % divisor;
  }
  function isGecko() {
    return typeof CSS !== "undefined" && CSS.supports("-moz-appearance", "none");
  }
  function isWebKit() {
    return typeof CSS !== "undefined" && CSS.supports("-webkit-nbsp-mode", "space");
  }
  function roundedMs(value) {
    return Math.round(value * 10) / 10;
  }
  function toMs(cssDuration) {
    if (!cssDuration)
      return 0;
    if (cssDuration.endsWith("ms")) {
      return parseFloat(cssDuration.slice(0, -2));
    } else if (cssDuration.endsWith("s")) {
      return parseFloat(cssDuration.slice(0, -1)) * 1e3;
    }
    return 0;
  }
  function getRelativeBounds(parent, child) {
    const parentBound = parent.getBoundingClientRect();
    const childBound = child.getBoundingClientRect();
    return new DOMRect(childBound.x - parentBound.x, childBound.y - parentBound.y, childBound.width, childBound.height);
  }
  function getRelativeLayoutBounds(parent, child) {
    let x = 0;
    let y2 = 0;
    let element = child;
    while (element && element !== parent) {
      x += element.offsetLeft;
      y2 += element.offsetTop;
      element = element.offsetParent;
    }
    if (element !== parent) {
      return getRelativeBounds(parent, child);
    }
    return new DOMRect(x, y2, Math.max(child.offsetWidth, child.scrollWidth), Math.max(child.offsetHeight, child.scrollHeight));
  }

  // node_modules/@braccato/core/dist/engine/letterPlans.js
  var LETTER_WAVE_CREST_OFFSET = 0.4;
  var GECKO_REDRAW = isGecko();
  var GECKO_REDRAW_KEYFRAMES = [{ opacity: 0 }, { opacity: -2e-3 }, { opacity: 0 }];
  var GECKO_REDRAW_PERIOD_MS = 200;
  function swipeRamp({ highlight }) {
    return {
      easing: highlight.swipeEasing,
      startFrom: highlight.swipeStartFrom,
      startTo: highlight.swipeStartTo,
      endFrom: highlight.swipeEndFrom,
      endTo: highlight.swipeEndTo
    };
  }
  function linearForwardSwipeWindows(swipe2, letterCount, swipeDurationMs) {
    if (swipe2.easing !== "linear" || swipeDurationMs <= 0 || letterCount <= 0)
      return null;
    const startFrom = Number.parseFloat(swipe2.startFrom);
    const startTo = Number.parseFloat(swipe2.startTo);
    const endFrom = Number.parseFloat(swipe2.endFrom);
    const endTo = Number.parseFloat(swipe2.endTo);
    const finite = [startFrom, startTo, endFrom, endTo].every(Number.isFinite);
    if (!finite || startTo <= startFrom || endTo <= endFrom)
      return null;
    const startAt = (timeMs) => startFrom + (startTo - startFrom) * timeMs / swipeDurationMs;
    const endAt = (timeMs) => endFrom + (endTo - endFrom) * timeMs / swipeDurationMs;
    const timeWhenEndReaches = (value) => swipeDurationMs * (value - endFrom) / (endTo - endFrom);
    const timeWhenStartReaches = (value) => swipeDurationMs * (value - startFrom) / (startTo - startFrom);
    const windows = [];
    for (let index = 0; index < letterCount; index++) {
      const beginMs = clamp(timeWhenEndReaches(index / letterCount), 0, swipeDurationMs);
      const finishMs = clamp(timeWhenStartReaches((index + 1) / letterCount), 0, swipeDurationMs);
      windows.push({
        delayMs: beginMs,
        durationMs: Math.max(finishMs - beginMs, 1),
        from: { start: startAt(beginMs), end: endAt(beginMs) },
        to: { start: startAt(finishMs), end: endAt(finishMs) }
      });
    }
    return windows;
  }
  function planLetterWave(swipe2, letterCount, wordDurationMs, swipeDurationMs, swipeLeadMs, floatDurationMs) {
    const windows = linearForwardSwipeWindows({ ...swipe2, easing: "linear" }, letterCount, swipeDurationMs);
    if (!windows)
      return evenlySpreadWaves(letterCount, wordDurationMs, floatDurationMs);
    const riseMs = floatDurationMs * LETTER_WAVE_CREST_OFFSET;
    return windows.map((window2) => {
      const touchedMs = window2.delayMs - swipeLeadMs;
      const lightingMs = window2.durationMs;
      if (lightingMs > riseMs)
        return { delayMs: touchedMs, durationMs: lightingMs / LETTER_WAVE_CREST_OFFSET };
      return { delayMs: touchedMs + lightingMs - riseMs, durationMs: floatDurationMs };
    });
  }
  function evenlySpreadWaves(letterCount, wordDurationMs, floatDurationMs) {
    return Array.from({ length: letterCount }, (_2, index) => ({
      delayMs: wordDurationMs * index / letterCount,
      durationMs: floatDurationMs
    }));
  }

  // node_modules/@braccato/core/dist/engine/sweepPlans.js
  function swipeStops(swipe2) {
    const startFrom = Number.parseFloat(swipe2.startFrom);
    const startTo = Number.parseFloat(swipe2.startTo);
    const fade = Number.parseFloat(swipe2.endTo) - startTo;
    if (![startFrom, startTo, fade].every(Number.isFinite) || startTo <= startFrom)
      return null;
    return { startFrom, startTo, fade: Math.max(fade, 0) };
  }
  var SWEEP_REST = 1.5;
  function cellFade(swipe2, span) {
    const stops = swipeStops(swipe2);
    return stops && span.width > 0 ? stops.fade / span.width : 0;
  }
  function planCellSweep(swipe2, span, rtl) {
    const stops = swipeStops(swipe2);
    if (!stops || span.width <= 0)
      return null;
    const fade = stops.fade / span.width;
    const maskWidths = 3 + fade;
    const sign = rtl ? -1 : 1;
    const startAt = (progress) => (stops.startFrom + (stops.startTo - stops.startFrom) * progress - span.start) / span.width;
    const progressAt = (start) => (start * span.width + span.start - stops.startFrom) / (stops.startTo - stops.startFrom);
    const offsets = [0, progressAt(-fade), progressAt(SWEEP_REST), 1].map((offset) => clamp(offset, 0, 1));
    const unique = offsets.filter((offset, position) => offsets.indexOf(offset) === position);
    const mask = [];
    const text = [];
    for (const offset of unique) {
      const behind = sign * (clamp(startAt(offset), -fade, SWEEP_REST) - SWEEP_REST);
      mask.push({ offset, translate: `${behind * 100 / maskWidths}% 0` });
      text.push({ offset, translate: `${-behind * 100}% 0` });
    }
    return { mask, text };
  }

  // node_modules/@braccato/core/dist/engine/contextSweep.js
  function placeContextSweeps(line, config) {
    for (const part of line.parts)
      if (part.sweepContext)
        part.sweepContext.unplaced = true;
    const placements = line.parts.flatMap((part) => part.sweepContext ? [measure(part)] : []);
    for (const placement of placements)
      if (placement)
        place(placement, config);
  }
  var WORD_COLORS = ["--blyrics-lyric-active-color", "--blyrics-glow-color"];
  function measure(part) {
    const word = part.lyricElement;
    const run = word.closest(`.${BIDI_RUN_CLASS}:not(.${HIGHLIGHT_RUN_CLASS})`);
    const contentLine = run?.parentElement;
    if (!run || !contentLine || !part.sweepContext || typeof word.getClientRects !== "function")
      return null;
    const lineRect = contentLine.getBoundingClientRect();
    const scale = contentLine.offsetWidth > 0 ? lineRect.width / contentLine.offsetWidth : 1;
    const local = (rect) => ({
      x: (rect.left - lineRect.left) / scale,
      y: (rect.top - lineRect.top) / scale,
      width: rect.width / scale,
      height: rect.height / scale
    });
    const runBox = local(run.getBoundingClientRect());
    const fragments = Array.from(word.getClientRects(), local).filter((box) => box.width > 0);
    if (fragments.length === 0)
      return null;
    const style = word.ownerDocument.defaultView?.getComputedStyle(part.highlightElement);
    const colors = WORD_COLORS.map((name) => [name, style?.getPropertyValue(name).trim() ?? ""]);
    const key = JSON.stringify([[runBox, fragments].flat().map((box) => Object.values(box).map(Math.round)), colors]);
    return { part, context: part.sweepContext, contentLine, run, runBox, fragments, colors, key };
  }
  function hasUnplacedContextSweeps(line) {
    return line.isAnimating && line.parts.some((part) => part.sweepContext?.unplaced);
  }
  function place({ part, context, contentLine, run, runBox, fragments, colors, key }, config) {
    const placedAt = key + JSON.stringify(swipeRamp(config));
    if (context.placedAt === placedAt && context.host?.isConnected) {
      context.unplaced = false;
      return;
    }
    context.host?.remove();
    const doc = contentLine.ownerDocument;
    const host = doc.createElement("span");
    host.classList.add(SWEEP_CONTEXT_CLASS);
    host.setAttribute("aria-hidden", "true");
    for (const [name, value] of colors)
      if (value)
        host.style.setProperty(name, value);
    const wordIndex = Array.from(run.querySelectorAll(`.${WORD_CLASS}`)).indexOf(part.lyricElement);
    const lineCopy = run.cloneNode(true);
    lineCopy.classList.add(SWEEP_CLONE_CLASS);
    lineCopy.querySelectorAll(`.${WORD_CLASS}`)[wordIndex]?.classList.add(SWEEP_TARGET_CLASS);
    const wordWidth = fragments.reduce((sum, box) => sum + box.width, 0);
    const direction = part.lyricElement.classList.contains(RTL_CLASS) ? "rtl" : "ltr";
    let start = 0;
    const cells = fragments.map((box) => {
      const window2 = doc.createElement("span");
      window2.classList.add(SWEEP_WINDOW_CLASS);
      window2.dir = direction;
      Object.assign(window2.style, {
        left: `${box.x}px`,
        top: `${box.y}px`,
        width: `${box.width}px`,
        height: `${box.height}px`
      });
      const span = { start: start / wordWidth, width: box.width / wordWidth };
      start += box.width;
      window2.style.setProperty("--blyrics-sweep-fade", String(cellFade(swipeRamp(config), span)));
      const cell = createSweepCell(doc, window2, (into) => {
        const copy = lineCopy.cloneNode(true);
        Object.assign(copy.style, {
          left: `${runBox.x - box.x}px`,
          top: `${runBox.y - box.y}px`,
          width: `${runBox.width}px`
        });
        into.appendChild(copy);
        return void 0;
      });
      host.appendChild(window2);
      return { ...cell, span };
    });
    contentLine.appendChild(host);
    context.host = host;
    context.placedAt = placedAt;
    context.unplaced = false;
    part.sweep = cells.length > 0 ? cells : void 0;
  }

  // node_modules/@braccato/core/dist/engine/motionCurves.js
  var TOLERANCE_PX = 0.1;
  var LONGEST_STOP_SPAN_MS = 100;
  var SHORTEST_STOP_SPAN_MS = 1;
  function curveEndMs(curve) {
    return curve.startMs + curve.durationMs;
  }
  function isRunningAt(curve, timeMs) {
    return curve.startMs <= timeMs && timeMs < curveEndMs(curve);
  }
  function offsetAt(curves, timeMs, easingOf) {
    return curves.filter((curve) => isRunningAt(curve, timeMs)).reduce((sum, curve) => sum + easedOffset(curve, easingOf(curve.easing), timeMs), 0);
  }
  function bakeMotion(curves, nowMs, easingOf) {
    if (curves.length === 1)
      return exactly(curves[0]);
    const endsMs = [...new Set(curves.map(curveEndMs))].sort((a, b2) => a - b2);
    const stops = [];
    let fromMs = nowMs;
    for (const toMs2 of endsMs) {
      const running = curves.filter((curve) => curve.startMs <= fromMs && curveEndMs(curve) >= toMs2).map((curve) => ({ curve, easing: easingOf(curve.easing) }));
      const path = (timeMs) => {
        let offsetPx = 0;
        for (const { curve, easing: easing2 } of running)
          offsetPx += easedOffset(curve, easing2, timeMs);
        return offsetPx;
      };
      const fromPx = path(fromMs);
      if (stops.at(-1)?.offsetPx !== fromPx)
        stops.push({ timeMs: fromMs, offsetPx: fromPx });
      const spans = Math.ceil((toMs2 - fromMs) / LONGEST_STOP_SPAN_MS);
      for (let span = 1; span <= spans; span++) {
        const spanEndMs = fromMs + (toMs2 - fromMs) * span / spans;
        appendStops(path, stops[stops.length - 1], { timeMs: spanEndMs, offsetPx: path(spanEndMs) }, stops);
      }
      fromMs = toMs2;
    }
    const durationMs = endsMs[endsMs.length - 1] - nowMs;
    const fullScalePx = Math.max(...stops.map((stop) => Math.abs(stop.offsetPx))) || 1;
    const easing = `linear(${stops.map(({ timeMs, offsetPx }) => `${rounded(offsetPx / fullScalePx)} ${rounded(100 * (timeMs - nowMs) / durationMs)}%`).join(", ")})`;
    return {
      keyframes: [
        { translate: translateOf(0), easing },
        { translate: translateOf(fullScalePx), easing: "linear" }
      ],
      startMs: nowMs,
      durationMs
    };
  }
  function appendStops(path, from, to, stops) {
    const middleMs = (from.timeMs + to.timeMs) / 2;
    const middle = { timeMs: middleMs, offsetPx: path(middleMs) };
    const chordPx = (from.offsetPx + to.offsetPx) / 2;
    if (Math.abs(middle.offsetPx - chordPx) <= TOLERANCE_PX || to.timeMs - from.timeMs <= SHORTEST_STOP_SPAN_MS) {
      stops.push(to);
      return;
    }
    appendStops(path, from, middle, stops);
    appendStops(path, middle, to, stops);
  }
  function exactly(curve) {
    return {
      keyframes: [
        { translate: translateOf(curve.fromPx), easing: curve.easing },
        { translate: translateOf(curve.toPx), easing: curve.endEasing }
      ],
      startMs: curve.startMs,
      durationMs: curve.durationMs
    };
  }
  function easedOffset(curve, easing, timeMs) {
    const progress = curve.durationMs > 0 ? Math.min(1, (timeMs - curve.startMs) / curve.durationMs) : 1;
    return curve.fromPx + (curve.toPx - curve.fromPx) * easing(progress);
  }
  function translateOf(offsetPx) {
    return `0px ${Math.round(offsetPx * 1e3) / 1e3}px`;
  }
  function rounded(value) {
    return Math.round(value * 1e6) / 1e6;
  }

  // node_modules/@braccato/core/dist/engine/elementMotion.js
  var EASING_TABLE_STEPS = 128;
  function timelineNow(engine) {
    const timelineTime = engine.document.timeline?.currentTime;
    return typeof timelineTime === "number" ? timelineTime : Date.now();
  }
  function addElementCurve(engine, element, curve) {
    const nowMs = timelineNow(engine);
    playCurves(engine, element, [...runningCurves(engine, element, nowMs), curve], nowMs);
  }
  function removeElementCurves(engine, element, kind) {
    const nowMs = timelineNow(engine);
    const running = runningCurves(engine, element, nowMs);
    if (!running.some((curve) => curve.kind === kind))
      return;
    playCurves(engine, element, running.filter((curve) => curve.kind !== kind), nowMs);
  }
  function stopElementMotion(engine, element) {
    const motion = engine.elementMotions.get(element);
    if (!motion)
      return;
    engine.elementMotions.delete(element);
    motion.animation.cancel();
    for (const curve of motion.curves)
      curve.onEnd?.();
  }
  function stopAllElementMotion(engine) {
    for (const element of [...engine.elementMotions.keys()])
      stopElementMotion(engine, element);
  }
  function elementMotionOffsetPx(engine, element) {
    const motion = engine.elementMotions.get(element);
    return motion ? offsetAt(motion.curves, timelineNow(engine), easingLookup(engine)) : 0;
  }
  function runningCurves(engine, element, nowMs) {
    return (engine.elementMotions.get(element)?.curves ?? []).filter((curve) => curveEndMs(curve) > nowMs);
  }
  function playCurves(engine, element, curves, nowMs) {
    const previous = engine.elementMotions.get(element);
    for (const curve of previous?.curves ?? [])
      if (!curves.includes(curve))
        curve.onEnd?.();
    if (curves.length === 0) {
      engine.elementMotions.delete(element);
      previous?.animation.cancel();
      return;
    }
    const baked = bakeMotion(curves, nowMs, easingLookup(engine));
    const animation = element.animate(baked.keyframes, { duration: baked.durationMs, easing: "linear", fill: "none" });
    animation.startTime = baked.startMs;
    const motion = { animation, curves };
    engine.elementMotions.set(element, motion);
    previous?.animation.cancel();
    const settle = () => {
      if (engine.elementMotions.get(element) !== motion)
        return;
      engine.elementMotions.delete(element);
      for (const curve of curves)
        curve.onEnd?.();
    };
    animation.addEventListener("finish", settle, { once: true });
    animation.addEventListener("cancel", settle, { once: true });
  }
  function easingLookup(engine) {
    return (easing) => {
      let table = engine.easingTables.get(easing);
      if (!table) {
        table = sampleEasing(engine, easing);
        engine.easingTables.set(easing, table);
      }
      return tableEasing(table);
    };
  }
  function tableEasing(table) {
    return (progress) => {
      const position = Math.min(Math.max(progress, 0), 1) * EASING_TABLE_STEPS;
      const step = Math.min(Math.floor(position), EASING_TABLE_STEPS - 1);
      return table[step] + (table[step + 1] - table[step]) * (position - step);
    };
  }
  function sampleEasing(engine, easing) {
    const table = Float64Array.from({ length: EASING_TABLE_STEPS + 1 }, (_2, step) => step / EASING_TABLE_STEPS);
    const { KeyframeEffect: Effect, Animation: Player } = engine.window;
    if (typeof Effect !== "function" || typeof Player !== "function")
      return table;
    try {
      const effect = new Effect(null, null, { duration: EASING_TABLE_STEPS, easing, fill: "both" });
      const player = new Player(effect, null);
      for (let step = 0; step <= EASING_TABLE_STEPS; step++) {
        player.currentTime = step;
        table[step] = effect.getComputedTiming().progress ?? table[step];
      }
    } catch (error) {
      engine.host.log("Line motion easing could not be sampled, so it is treated as linear", easing, error);
    }
    return table;
  }

  // node_modules/@braccato/core/dist/engine/lineScrollStyle.js
  var FALLBACK_DURATION_MS = 750;
  var DEFAULT_TRAILING_DURATION = "calc(750ms + log(var(--blyrics-line-scroll-abs-relative-index) + 2, 2.71828) * 80ms + (var(--blyrics-line-scroll-abs-relative-index) + 1) * 20ms)";
  function themeSetting(property, defaultValue) {
    return [property, registerThemeSetting(property.slice(2), defaultValue)];
  }
  var THEME_SETTINGS = [
    themeSetting("--blyrics-line-scroll-duration", DEFAULT_TRAILING_DURATION),
    themeSetting("--blyrics-line-scroll-above-duration", "calc(750ms + min(var(--blyrics-line-scroll-abs-relative-index), 6) * 20ms)"),
    themeSetting("--blyrics-line-scroll-active-duration", ""),
    themeSetting("--blyrics-line-scroll-below-duration", DEFAULT_TRAILING_DURATION),
    themeSetting("--blyrics-line-scroll-timing-function", "var(--blyrics-lyric-scroll-timing-function)"),
    themeSetting("--blyrics-line-scroll-start-easing", "var(--blyrics-line-scroll-timing-function)"),
    themeSetting("--blyrics-line-scroll-end-easing", "linear"),
    themeSetting("--blyrics-line-scroll-above-start-easing", ""),
    themeSetting("--blyrics-line-scroll-active-start-easing", ""),
    themeSetting("--blyrics-line-scroll-below-start-easing", ""),
    themeSetting("--blyrics-line-scroll-above-end-easing", ""),
    themeSetting("--blyrics-line-scroll-active-end-easing", ""),
    themeSetting("--blyrics-line-scroll-below-end-easing", ""),
    themeSetting("--blyrics-line-scroll-translate-y-start", "var(--blyrics-line-scroll-delta-px)"),
    themeSetting("--blyrics-line-scroll-translate-y-end", "0px"),
    themeSetting("--blyrics-line-scroll-above-translate-y-start", ""),
    themeSetting("--blyrics-line-scroll-active-translate-y-start", ""),
    themeSetting("--blyrics-line-scroll-below-translate-y-start", ""),
    themeSetting("--blyrics-line-scroll-above-translate-y-end", ""),
    themeSetting("--blyrics-line-scroll-active-translate-y-end", ""),
    themeSetting("--blyrics-line-scroll-below-translate-y-end", "")
  ];
  var TRANSLATE_SETTINGS = THEME_SETTINGS.filter(([property]) => property.includes("translate-y")).map(([, setting]) => setting);
  var INDEX_PROPERTY = "--blyrics-line-scroll-index";
  var ACTIVE_INDEX_PROPERTY = "--blyrics-line-scroll-active-index";
  var RELATIVE_INDEX_PROPERTY = "--blyrics-line-scroll-relative-index";
  var ABS_RELATIVE_INDEX_PROPERTY = "--blyrics-line-scroll-abs-relative-index";
  var SIDE_PROPERTY = "--blyrics-line-scroll-side";
  var DELTA_PROPERTY = "--blyrics-line-scroll-delta-px";
  var DISTANCE_PROPERTY = "--blyrics-line-scroll-distance-px";
  var INLINE_PROPERTIES = [
    INDEX_PROPERTY,
    ACTIVE_INDEX_PROPERTY,
    RELATIVE_INDEX_PROPERTY,
    ABS_RELATIVE_INDEX_PROPERTY,
    SIDE_PROPERTY,
    DELTA_PROPERTY,
    DISTANCE_PROPERTY,
    ...THEME_SETTINGS.map(([property]) => property)
  ];
  function themeOverridesScrollTranslate() {
    return TRANSLATE_SETTINGS.some((setting) => setting.isManuallySet());
  }
  function writeScrollVariables(lineElement, variables) {
    const style = lineElement.style;
    style.setProperty(INDEX_PROPERTY, String(variables.index));
    style.setProperty(ACTIVE_INDEX_PROPERTY, String(variables.activeIndex));
    style.setProperty(RELATIVE_INDEX_PROPERTY, String(variables.relativeIndex));
    style.setProperty(ABS_RELATIVE_INDEX_PROPERTY, String(Math.abs(variables.relativeIndex)));
    style.setProperty(SIDE_PROPERTY, variables.side);
    style.setProperty(DELTA_PROPERTY, `${variables.deltaPx}px`);
    style.setProperty(DISTANCE_PROPERTY, `${Math.abs(variables.deltaPx)}px`);
    for (const [property, setting] of THEME_SETTINGS) {
      const value = setting.getStringValue().trim();
      if (value)
        style.setProperty(property, value);
      else
        style.removeProperty(property);
    }
  }
  function clearScrollVariables(lineElement) {
    for (const property of INLINE_PROPERTIES)
      lineElement.style.removeProperty(property);
  }
  function scrollVariable(name, side, differential, fallback) {
    const shared = `var(--blyrics-line-scroll-${name}, ${fallback})`;
    return differential ? `var(--blyrics-line-scroll-${side}-${name}, ${shared})` : shared;
  }
  function resolveScrollTimings(engine, lines, { lineScroll }) {
    const differential = lineScroll.differentialEffects;
    const durations = batchProbeComputedStyle(engine, lines, "transition-duration", (line) => scrollVariable("duration", line.side, differential, `${FALLBACK_DURATION_MS}ms`), (style) => {
      const durationMs = toMs(style.transitionDuration.split(",")[0].trim());
      return durationMs > 0 ? durationMs : FALLBACK_DURATION_MS;
    });
    const easingsAt = (keyframe) => batchProbeComputedStyle(engine, lines, "transition-timing-function", (line) => scrollVariable(`${keyframe}-easing`, line.side, differential, `var(--blyrics-line-scroll-timing-function, ${lineScroll.easing})`), (style) => style.transitionTimingFunction.trim() || lineScroll.easing);
    const startEasings = easingsAt("start");
    const endEasings = easingsAt("end");
    return lines.map((_2, index) => ({
      durationMs: durations[index],
      startEasing: startEasings[index],
      endEasing: endEasings[index]
    }));
  }
  function resolveThemedTranslates(engine, lines, { lineScroll }) {
    const translatesAt = (keyframe) => batchProbeComputedStyle(engine, lines, "translate", (line) => {
      const fallback = keyframe === "start" ? "var(--blyrics-line-scroll-delta-px, 0px)" : "0px";
      return `0 ${scrollVariable(`translate-y-${keyframe}`, line.side, lineScroll.differentialEffects, fallback)}`;
    }, (style) => style.translate).map((translate, index) => translateYPx(translate, lines[index].heightPx));
    return { start: translatesAt("start"), end: translatesAt("end") };
  }
  function translateYPx(translate, heightPx) {
    const value = translate.trim();
    if (value === "" || value === "none")
      return 0;
    const [, y2 = "0px"] = value.match(/calc\([^)]*\)|\S+/g) ?? [];
    const terms = y2.replace(/^calc\((.*)\)$/, "$1").replace(/\s+-\s+/g, " + -").split(/\s+\+\s+/);
    let px = 0;
    for (const term of terms) {
      const length = term.trim().match(/^(-?[\d.]+(?:e-?\d+)?)(px|%)?$/);
      if (!length || length[2] === void 0 && Number(length[1]) !== 0)
        return null;
      px += length[2] === "%" ? Number(length[1]) * heightPx / 100 : Number(length[1]);
    }
    return px;
  }
  function batchProbeComputedStyle(engine, lines, property, probeValue, readValue) {
    const previous = lines.map(({ lineElement }) => ({
      value: lineElement.style.getPropertyValue(property),
      priority: lineElement.style.getPropertyPriority(property)
    }));
    for (const line of lines)
      line.lineElement.style.setProperty(property, probeValue(line), "important");
    const values = lines.map((line) => readValue(engine.window.getComputedStyle(line.lineElement)));
    lines.forEach(({ lineElement }, index) => {
      const { value, priority } = previous[index];
      if (value)
        lineElement.style.setProperty(property, value, priority);
      else
        lineElement.style.removeProperty(property);
    });
    return values;
  }

  // node_modules/@braccato/core/dist/engine/lineScroll.js
  var SCROLL_PREPARE_LEAD_MS = 120;
  var LINE_SCROLL_WILL_CHANGE_VALUE = "transform, translate";
  var SAME_SCROLL_TOLERANCE_PX = 2;
  function commitOrPrepareLineScroll(engine, request) {
    const pending = engine.pendingLineScroll;
    if (pending && pendingScrollMatches(pending, request)) {
      engine.pendingLineScroll = null;
      startLineScroll(engine, pending.plan);
      return;
    }
    dropPendingLineScroll(engine);
    const plan = planLineScroll(engine, request);
    if (plan)
      startLineScroll(engine, plan);
  }
  function prepareUpcomingLineScroll(engine, request) {
    const pending = engine.pendingLineScroll;
    if (pending && pendingScrollMatches(pending, request))
      return;
    dropPendingLineScroll(engine);
    const plan = planLineScroll(engine, request);
    if (!plan)
      return;
    const { activeLine, fromScrollTop, toScrollTop } = request;
    engine.pendingLineScroll = { plan, activeLineElement: activeLine.lyricElement, fromScrollTop, toScrollTop };
  }
  function dropPendingLineScroll(engine) {
    const pending = engine.pendingLineScroll;
    if (!pending)
      return;
    for (const line of pending.plan)
      releaseLine(engine, line.lineElement, line.token);
    engine.pendingLineScroll = null;
  }
  function pendingScrollMatches(pending, request) {
    return pending.activeLineElement === request.activeLine.lyricElement && Math.abs(pending.fromScrollTop - request.fromScrollTop) <= SAME_SCROLL_TOLERANCE_PX && Math.abs(pending.toScrollTop - request.toScrollTop) <= SAME_SCROLL_TOLERANCE_PX;
  }
  function planLineScroll(engine, request) {
    const { lines, config } = request;
    const activeIndex = lines.findIndex((line) => line.lyricElement === request.activeLine.lyricElement);
    if (!config.enabled.scroll || activeIndex < 0)
      return null;
    const deltaPx = request.toScrollTop - request.fromScrollTop;
    const translateThemed = themeOverridesScrollTranslate();
    const targets = [];
    for (let index = 0; index < lines.length; index++) {
      const line = lines[index];
      if (!isLineVisibleDuringScroll(line, request.fromScrollTop, request.toScrollTop, request.viewportHeight))
        continue;
      const lineElement = line.lyricElement;
      const relativeIndex = index - activeIndex;
      const side = scrollSide(relativeIndex, deltaPx);
      const timingKey = `${side}|${Math.abs(relativeIndex)}`;
      const cachedTiming = engine.cachedLineScrollTiming.get(timingKey);
      targets.push({
        lineElement,
        side,
        heightPx: line.height,
        token: claimLine(engine, lineElement),
        relativeIndex,
        timingKey,
        cachedTiming
      });
      if (translateThemed || !cachedTiming) {
        writeScrollVariables(lineElement, { index, activeIndex, relativeIndex, side, deltaPx });
      }
    }
    const timings = getOrResolveScrollTimings(engine, targets, config);
    const translates = translateThemed ? resolveThemedTranslates(engine, targets, config) : null;
    const staggerScale = staggerScaleKeepingLinesApart(lines, activeIndex, Math.abs(deltaPx), request.continuesEngineScroll);
    const activeDurationMs = timings[targets.findIndex((target) => target.relativeIndex === 0)]?.durationMs;
    return targets.map(({ lineElement, side, token }, index) => {
      const timing = timings[index];
      return {
        lineElement,
        side,
        token,
        durationMs: activeDurationMs === void 0 ? timing.durationMs : activeDurationMs + (timing.durationMs - activeDurationMs) * staggerScale,
        startEasing: timing.startEasing,
        endEasing: timing.endEasing,
        startPx: translates?.start[index] ?? deltaPx,
        endPx: translates?.end[index] ?? 0
      };
    });
  }
  function scrollSide(relativeIndex, deltaPx) {
    const scrollsUp = deltaPx < 0;
    if (relativeIndex < 0)
      return scrollsUp ? "below" : "above";
    if (relativeIndex > 0)
      return scrollsUp ? "above" : "below";
    return "active";
  }
  function getOrResolveScrollTimings(engine, targets, config) {
    const misses = targets.filter((target) => target.cachedTiming === void 0);
    const resolved = /* @__PURE__ */ new Map();
    if (misses.length > 0) {
      resolveScrollTimings(engine, misses, config).forEach((timing, index) => {
        engine.cachedLineScrollTiming.set(misses[index].timingKey, timing);
        resolved.set(misses[index], timing);
      });
    }
    return targets.map((target) => target.cachedTiming ?? resolved.get(target));
  }
  function staggerScaleKeepingLinesApart(lines, activeIndex, distancePx, continuesEngineScroll) {
    if (continuesEngineScroll)
      return 1;
    const active = lines[activeIndex];
    const neighbourSteps = [lines[activeIndex - 1], lines[activeIndex + 1]].filter((neighbour) => neighbour !== void 0).map((neighbour) => Math.abs(active.position - neighbour.position));
    const stepPx = neighbourSteps.length > 0 ? Math.min(...neighbourSteps) : active.height;
    return Math.min(1, stepPx / distancePx);
  }
  function startLineScroll(engine, plan) {
    const startMs = timelineNow(engine);
    for (const line of plan) {
      if (!line.lineElement.isConnected || !ownsLine(engine, line.lineElement, line.token))
        continue;
      const scroll = { lineElement: line.lineElement, token: line.token, durationMs: line.durationMs };
      engine.runningLineScrolls.push(scroll);
      addElementCurve(engine, line.lineElement, {
        kind: "scroll",
        startMs,
        durationMs: line.durationMs,
        fromPx: line.startPx,
        toPx: line.endPx,
        easing: line.startEasing,
        endEasing: line.endEasing,
        onEnd: () => endLineScroll(engine, scroll)
      });
    }
  }
  function claimLine(engine, lineElement) {
    const token = ++engine.lineScrollAnimationToken;
    engine.lineScrollElementTokens.set(lineElement, token);
    return token;
  }
  function ownsLine(engine, lineElement, token) {
    return engine.lineScrollElementTokens.get(lineElement) === token;
  }
  function releaseLine(engine, lineElement, token) {
    if (!ownsLine(engine, lineElement, token))
      return;
    clearScrollVariables(lineElement);
    engine.lineScrollElementTokens.delete(lineElement);
  }
  function endLineScroll(engine, scroll) {
    const index = engine.runningLineScrolls.indexOf(scroll);
    if (index !== -1)
      engine.runningLineScrolls.splice(index, 1);
    releaseLine(engine, scroll.lineElement, scroll.token);
  }
  function clearLineScrolls(engine) {
    const scrolledElements = new Set(engine.runningLineScrolls.map((scroll) => scroll.lineElement));
    for (const element of scrolledElements)
      removeElementCurves(engine, element, "scroll");
    for (const scroll of [...engine.runningLineScrolls])
      endLineScroll(engine, scroll);
  }
  function isLineVisibleDuringScroll(line, fromScrollTop, toScrollTop, viewportHeight) {
    const visibleTop = Math.min(fromScrollTop, toScrollTop);
    const visibleBottom = Math.max(fromScrollTop, toScrollTop) + viewportHeight;
    return line.position + line.height >= visibleTop && line.position <= visibleBottom;
  }
  function getLineScrollItems(engine, lines) {
    const trailing = [engine.cachedCreditsItem, engine.cachedFooterItem].filter((item) => item !== null);
    return trailing.length > 0 ? [...lines, ...trailing] : lines;
  }
  function measureTrailingItem(lyricsElement, className) {
    const element = lyricsElement.querySelector(`:scope > .${className}`);
    if (!element)
      return null;
    const bounds = getRelativeLayoutBounds(lyricsElement, element);
    return { lyricElement: element, position: bounds.y, height: bounds.height };
  }

  // node_modules/@braccato/core/dist/engine/culling.js
  var ONE_VIEWPORT_OVERSCAN = "100% 0px 100% 0px";
  function setupLineCullObserver(engine) {
    engine.lineCullObserver?.disconnect();
    engine.lineCullObserver = null;
    clearOffscreenLineCulling(engine);
    const Observer = engine.window.IntersectionObserver;
    if (engine.layout === "stage" || typeof Observer !== "function" || engine.lines.length === 0)
      return;
    engine.host.getScrollElement()?.style.setProperty("overflow-anchor", "none");
    pinCulledLineHeights(engine);
    const observer = new Observer((entries) => {
      for (const entry of entries) {
        const element = entry.target;
        if (entry.isIntersecting) {
          if (engine.culledLineElements.delete(element))
            uncullLine(element);
          restartUnplacedLine(engine, element);
        } else if (!engine.culledLineElements.has(element)) {
          cullLine(element);
          engine.culledLineElements.add(element);
        }
      }
    }, { root: null, rootMargin: ONE_VIEWPORT_OVERSCAN, threshold: 0 });
    for (const line of engine.lines)
      observer.observe(line.lyricElement);
    engine.lineCullObserver = observer;
  }
  function restartUnplacedLine(engine, element) {
    const line = engine.lines.find((candidate) => candidate.lyricElement === element);
    if (line && hasUnplacedContextSweeps(line))
      resetLineAnimationState(line);
  }
  function clearOffscreenLineCulling(engine) {
    for (const element of engine.culledLineElements)
      uncullLine(element);
    engine.culledLineElements = /* @__PURE__ */ new Set();
  }
  function pinCulledLineHeights(engine) {
    const renderedHeights = engine.lines.map((line) => line.lyricElement.offsetHeight);
    engine.lines.forEach((line, index) => {
      line.lyricElement.style.setProperty("contain-intrinsic-block-size", `auto ${renderedHeights[index]}px`);
    });
  }
  function cullLine(element) {
    element.style.setProperty("content-visibility", "auto");
  }
  function uncullLine(element) {
    element.style.removeProperty("content-visibility");
  }
  function updateVisibleLyricWillChange(engine, lines, fromScrollTop, toScrollTop, viewportHeight) {
    const visibleElements = /* @__PURE__ */ new Set();
    for (const line of lines) {
      if (!isLineVisibleDuringScroll(line, fromScrollTop, toScrollTop, viewportHeight))
        continue;
      line.lyricElement.style.setProperty("will-change", LINE_SCROLL_WILL_CHANGE_VALUE);
      visibleElements.add(line.lyricElement);
    }
    for (const element of engine.visibleWillChangeElements) {
      if (!visibleElements.has(element))
        element.style.removeProperty("will-change");
    }
    engine.visibleWillChangeElements = visibleElements;
  }
  function clearVisibleLyricWillChange(engine) {
    for (const element of engine.visibleWillChangeElements)
      element.style.removeProperty("will-change");
    engine.visibleWillChangeElements = /* @__PURE__ */ new Set();
  }

  // node_modules/@braccato/core/dist/engine/motionPreference.js
  var REDUCED_MOTION_QUERY = "(prefers-reduced-motion: reduce)";

  // node_modules/@braccato/core/dist/engine/decorationSlides.js
  var DECORATION_SLIDE_MS = 350;
  var DECORATION_SLIDE_EASING = "cubic-bezier(0.25, 1, 0.5, 1)";
  var DECORATION_MIN_SHIFT_PX = 0.5;
  function slideElementBy(engine, element, dy) {
    addElementCurve(engine, element, {
      kind: "slide",
      startMs: timelineNow(engine),
      durationMs: DECORATION_SLIDE_MS,
      fromPx: dy,
      toPx: 0,
      easing: DECORATION_SLIDE_EASING,
      endEasing: "linear"
    });
  }
  function decorationSlideAllowed(engine, container) {
    if (engine.window.matchMedia(REDUCED_MOTION_QUERY).matches)
      return false;
    return engine.window.getComputedStyle(container).getPropertyValue("--blyrics-animate-decoration-entry").trim() !== "0";
  }
  function lineDecorators(lineElement) {
    return [
      ...lineElement.querySelectorAll(`.${ROMANIZED_LYRICS_CLASS}`),
      ...lineElement.querySelectorAll(`.${TRANSLATED_LYRICS_CLASS}`)
    ];
  }
  function captureDecorationSlide(engine) {
    const container = engine.lyricsContainer;
    if (!container || engine.layout === "stage" || !decorationSlideAllowed(engine, container))
      return null;
    const before = engine.lines.map((line) => ({
      line,
      position: line.position,
      decorations: new Map(line.decorations)
    }));
    return () => {
      for (const { line, position, decorations } of before) {
        const lineShift = position - line.position;
        if (Math.abs(lineShift) >= DECORATION_MIN_SHIFT_PX)
          slideElementBy(engine, line.lyricElement, lineShift);
        for (const [element, was] of decorations) {
          const now = line.decorations.get(element);
          if (now === void 0)
            continue;
          const ownShift = was - now - lineShift;
          if (Math.abs(ownShift) >= DECORATION_MIN_SHIFT_PX)
            slideElementBy(engine, element, ownShift);
        }
      }
    };
  }

  // node_modules/@braccato/core/dist/engine/cssValues.js
  function clearStyleCaches(engine) {
    dropPendingLineScroll(engine);
    engine.cachedDurations.clear();
    engine.cachedCSSValues.clear();
    engine.cachedAnimationSettings = null;
    engine.cachedLineScrollTiming.clear();
  }
  function getCSSValue(engine, lyricsElement, property, fallback) {
    let value = engine.cachedCSSValues.get(property);
    if (value === void 0) {
      value = engine.window.getComputedStyle(lyricsElement).getPropertyValue(property).trim() || fallback;
      engine.cachedCSSValues.set(property, value);
    }
    return value;
  }
  function getCSSDurationInMs(engine, lyricsElement, property) {
    let duration = engine.cachedDurations.get(property);
    if (duration === void 0) {
      duration = toMs(getCSSValue(engine, lyricsElement, property, "0ms"));
      engine.cachedDurations.set(property, duration);
    }
    return duration;
  }
  function getCSSNumber(engine, lyricsElement, property, fallback) {
    const value = Number.parseFloat(getCSSValue(engine, lyricsElement, property, `${fallback}`));
    return Number.isFinite(value) ? value : fallback;
  }
  function createThemeReader(engine, lyricsElement) {
    const string = (property, fallback) => getCSSValue(engine, lyricsElement, property, fallback);
    const number = (property, fallback) => getCSSNumber(engine, lyricsElement, property, fallback);
    return {
      string,
      number,
      durationMs: (property, fallback) => Math.max(toMs(string(property, fallback)), 1),
      fraction: (property, fallback) => clamp(number(property, fallback), 0, 1),
      flag: (property, fallback) => {
        const value = string(property, fallback ? "1" : "0").toLowerCase();
        if (value === "false" || value === "off" || value === "none")
          return false;
        const numeric = Number.parseFloat(value);
        return Number.isFinite(numeric) ? numeric > 0 : fallback;
      }
    };
  }

  // node_modules/@braccato/core/dist/engine/clock.js
  var SMOOTH_PLAYBACK_CLOCK = isGecko();
  var CLOCK_RESYNC_THRESHOLD_S = 0.06;
  var CLOCK_SLEW_PER_S = 0.1;
  var NO_PLAYER_SNAPSHOT = -1;
  var playbackClock = {
    lastTime: 0,
    lastPlayState: false,
    lastEventCreationTime: NO_PLAYER_SNAPSHOT,
    smoothedTime: 0,
    smoothedAt: NO_PLAYER_SNAPSHOT
  };
  function smoothedPlaybackTime(previousTime, previousAt, rawTime, now, playbackRate) {
    if (previousAt === NO_PLAYER_SNAPSHOT)
      return rawTime;
    const elapsedS = Math.max(0, now - previousAt) / 1e3;
    const predictedTime = previousTime + elapsedS * playbackRate;
    const errorS = rawTime - predictedTime;
    if (errorS >= 0 || Math.abs(errorS) >= CLOCK_RESYNC_THRESHOLD_S)
      return rawTime;
    return predictedTime + errorS * Math.min(1, elapsedS * CLOCK_SLEW_PER_S);
  }
  var TIME_JUMP_THRESHOLD_S = 0.5;
  function advancePlaybackClock(reportedTimeS, { isPlaying, eventCreationTime, followPausedSeeks }, playbackRate, now) {
    const snapshotGapS = (eventCreationTime - playbackClock.lastEventCreationTime) / 1e3;
    const jumped = Math.abs(reportedTimeS - playbackClock.lastTime - snapshotGapS) > TIME_JUMP_THRESHOLD_S;
    const readsMediaClockDirectly = eventCreationTime === NO_PLAYER_SNAPSHOT;
    const mediaClockRanBackwards = readsMediaClockDirectly && isPlaying && reportedTimeS < playbackClock.lastTime - CLOCK_RESYNC_THRESHOLD_S;
    const seekedWhilePaused = followPausedSeeks && !isPlaying && !playbackClock.lastPlayState && reportedTimeS !== playbackClock.lastTime;
    playbackClock.lastTime = reportedTimeS;
    playbackClock.lastPlayState = isPlaying;
    playbackClock.lastEventCreationTime = eventCreationTime;
    const snapshotAgeS = isPlaying && !readsMediaClockDirectly ? (now - eventCreationTime) / 1e3 : 0;
    let timeS = reportedTimeS + snapshotAgeS;
    if (SMOOTH_PLAYBACK_CLOCK) {
      if (isPlaying && !jumped) {
        timeS = smoothedPlaybackTime(playbackClock.smoothedTime, playbackClock.smoothedAt, timeS, now, playbackRate);
      }
      playbackClock.smoothedTime = timeS;
      playbackClock.smoothedAt = isPlaying ? now : NO_PLAYER_SNAPSHOT;
    }
    return { timeS, isPlaying, jumped, mediaClockRanBackwards, seekedWhilePaused };
  }
  function lyricClockShiftS(engine, lyricsElement, options) {
    const syncTypeShiftS = engine.syncType === "richsync" ? getCSSDurationInMs(engine, lyricsElement, "--blyrics-richsync-timing-offset") / 1e3 - options.richsyncOffsetTrim : getCSSDurationInMs(engine, lyricsElement, "--blyrics-timing-offset") / 1e3 - options.lineOffsetTrim;
    return syncTypeShiftS - options.globalLyricOffset - options.lyricOffset;
  }
  function playerTimeForLyricTime(engine, lyricTimeS) {
    const options = engine.lastTickOptions;
    const lyricsElement = engine.lyricsContainer;
    if (!options || !lyricsElement)
      return lyricTimeS;
    return Math.max(0, lyricTimeS - lyricClockShiftS(engine, lyricsElement, options));
  }

  // node_modules/@braccato/core/dist/engine/passiveScroll.js
  var PASSIVE_SCROLL_ENABLED = registerThemeSetting("blyrics-passive-scroll-enabled", true);
  var SECONDS_PER_LINE = registerThemeSetting("blyrics-passive-scroll-seconds-per-line", 3.5);
  var BOTTOM_PAUSE_S = registerThemeSetting("blyrics-passive-scroll-bottom-pause-s", 1.5);
  var RESET_DURATION_S = registerThemeSetting("blyrics-passive-scroll-reset-duration-s", 0.6);
  var TOP_PAUSE_S = registerThemeSetting("blyrics-passive-scroll-top-pause-s", 0.8);
  var MAX_FRAME_STEP_S = 0.5;
  var DRIFT_SCROLL_TOLERANCE_PX = 1;
  function hasNoLyricsPlaceholder(engine) {
    return engine.lyricsContainer?.dataset.noLyrics === "true";
  }
  function hasUnsyncedLyrics(engine) {
    return engine.lyricsContainer !== null && engine.syncType === "none" && !hasNoLyricsPlaceholder(engine);
  }
  function startPassiveScrollLoop(engine) {
    if (engine.passiveRAFId !== null)
      return;
    engine.passiveRAFId = engine.window.requestAnimationFrame(() => passiveScrollFrame(engine));
  }
  function stopPassiveScrollLoop(engine) {
    if (engine.passiveRAFId === null)
      return;
    engine.window.cancelAnimationFrame(engine.passiveRAFId);
    engine.passiveRAFId = null;
  }
  function passiveScrollFrame(engine) {
    engine.passiveRAFId = null;
    if (!engine.passiveScrollEnabled || !PASSIVE_SCROLL_ENABLED.getBooleanValue() || !hasUnsyncedLyrics(engine))
      return;
    advancePassiveScroll(engine, playbackClock.lastPlayState);
    engine.passiveRAFId = engine.window.requestAnimationFrame(() => passiveScrollFrame(engine));
  }
  function advancePassiveScroll(engine, isPlaying) {
    if (!engine.host.isViewVisible() || engine.host.isLoaderActive())
      return;
    const scroller = engine.host.getScrollElement();
    if (!scroller)
      return;
    const now = Date.now();
    if (engine.passiveLastWallTime > 0 && isPlaying) {
      engine.passiveScrollAccumulatedTime += Math.min((now - engine.passiveLastWallTime) / 1e3, MAX_FRAME_STEP_S);
    }
    engine.passiveLastWallTime = now;
    if (engine.scrollResumeTime > now)
      return;
    if (engine.wasUserScrolling)
      resumeFromUserScroll(engine, scroller);
    const scrollDurationS = engine.lines.length * SECONDS_PER_LINE.getNumberValue();
    const maxScrollTop = scroller.scrollHeight - scroller.clientHeight;
    if (engine.lines.length === 0 || maxScrollTop <= 0)
      return;
    const scrollTop = passiveCycleScrollTop(engine.passiveScrollAccumulatedTime, scrollDurationS, maxScrollTop);
    scroller.scrollTop = scrollTop;
    engine.passiveScrollTop = scroller.scrollTop;
  }
  function isPassiveDriftScroll(engine) {
    const scrollTop = engine.host.getScrollElement()?.scrollTop;
    return engine.passiveScrollTop !== null && scrollTop !== void 0 && Math.abs(scrollTop - engine.passiveScrollTop) < DRIFT_SCROLL_TOLERANCE_PX;
  }
  function resumeFromUserScroll(engine, scroller) {
    engine.host.setResumeAffordanceVisible(false);
    engine.lyricsContainer?.classList.remove(USER_SCROLLING_CLASS);
    engine.wasUserScrolling = false;
    const maxScrollTop = scroller.scrollHeight - scroller.clientHeight;
    if (maxScrollTop <= 0)
      return;
    const scrollDurationS = engine.lines.length * SECONDS_PER_LINE.getNumberValue();
    engine.passiveScrollAccumulatedTime = scroller.scrollTop / maxScrollTop * scrollDurationS;
  }
  function passiveCycleScrollTop(playedS, scrollDurationS, maxScrollTop) {
    const reachesBottomS = scrollDurationS;
    const leavesBottomS = reachesBottomS + BOTTOM_PAUSE_S.getNumberValue();
    const resetDurationS = RESET_DURATION_S.getNumberValue();
    const reachesTopS = leavesBottomS + resetDurationS;
    const cycleS = playedS % (reachesTopS + TOP_PAUSE_S.getNumberValue());
    if (cycleS < reachesBottomS)
      return cycleS / scrollDurationS * maxScrollTop;
    if (cycleS < leavesBottomS)
      return maxScrollTop;
    if (cycleS < reachesTopS) {
      const remaining = 1 - (cycleS - leavesBottomS) / resetDurationS;
      return maxScrollTop * remaining * remaining;
    }
    return 0;
  }

  // node_modules/@braccato/core/dist/stage.js
  var STAGE_LEAD_S = 0.5;
  var STAGE_HANDOFF_S = 0.12;
  var STAGE_OVERLAP_S = 0.15;
  function overlapsPrevious(items, index) {
    const previous = items[index - 1];
    return previous !== void 0 && previous.kind === "line" && items[index].kind !== "blank" && items[index].start < previous.end - STAGE_OVERLAP_S;
  }
  function stageEnterTimes(items) {
    return items.map((item, index) => {
      const early = item.start - STAGE_LEAD_S;
      const previous = items[index - 1];
      if (item.kind === "credits" && previous?.kind === "instrumental")
        return (previous.start + previous.end) / 2;
      if (previous?.kind !== "line" || overlapsPrevious(items, index))
        return early;
      return Math.max(early, Math.min(previous.end, item.start) - STAGE_HANDOFF_S);
    });
  }
  function planStage(items, timeS) {
    const enterTimes = stageEnterTimes(items);
    let current = -1;
    enterTimes.forEach((enterTime, index) => {
      if (enterTime <= timeS)
        current = index;
    });
    const roles = items.map((_2, index) => index < current ? "gone" : index > current ? "queued" : "current");
    if (current < 0)
      return roles;
    const previous = items[current - 1];
    if (previous?.kind === "line" && overlapsPrevious(items, current) && timeS < previous.end) {
      roles[current - 1] = "previous";
    }
    return roles;
  }
  function stageTextSpan(offsetLeft, offsetWidth, box, textRects, padding, originX) {
    const whole = { left: offsetLeft, width: offsetWidth };
    if (box.width <= 0 || offsetWidth <= 0 || originX === 1)
      return whole;
    const scale = box.width / offsetWidth;
    let start = Number.POSITIVE_INFINITY;
    let end = Number.NEGATIVE_INFINITY;
    for (const rect of textRects) {
      if (rect.width <= 0)
        continue;
      start = Math.min(start, (rect.x - box.x) / scale);
      end = Math.max(end, (rect.x + rect.width - box.x) / scale);
    }
    if (start > end)
      return whole;
    const contentLeft = padding.left;
    const contentRight = offsetWidth - padding.right;
    if (originX === 0) {
      start = contentLeft;
    } else {
      const centre = (contentLeft + contentRight) / 2;
      const half = Math.max(end - centre, centre - start);
      start = centre - half;
      end = centre + half;
    }
    const left = Math.max(0, start - padding.left);
    const right = Math.min(offsetWidth, end + padding.right);
    return { left: offsetLeft + left, width: right - left };
  }
  function unionBox(box, next) {
    if (box === null)
      return next;
    const x = Math.min(box.x, next.x);
    const y2 = Math.min(box.y, next.y);
    return {
      x,
      y: y2,
      width: Math.max(box.x + box.width, next.x + next.width) - x,
      height: Math.max(box.y + box.height, next.y + next.height) - y2
    };
  }
  function queuedStageY(stageHeight, height, gap) {
    return stageHeight - height + gap;
  }
  function layoutStage(roles, items, metrics, previousY, geometry) {
    const { stageHeight, gap } = geometry;
    const current = roles.indexOf("current");
    const currentY = current >= 0 ? stageHeight - metrics[current].height : stageHeight;
    const placements = roles.map((role, index) => {
      const { height } = metrics[index];
      switch (role) {
        case "current":
          return { y: currentY, visible: true };
        case "previous":
          return { y: currentY - gap - height, visible: true };
        case "queued":
          return { y: queuedStageY(stageHeight, height, gap), visible: false };
        case "gone":
          return { y: previousY[index] ?? currentY, visible: false };
      }
    });
    let box = null;
    roles.forEach((role, index) => {
      const { kind } = items[index];
      if (role !== "current" && role !== "previous" || kind === "instrumental" || kind === "blank")
        return;
      const { height, left, width, originX } = metrics[index];
      const scale = geometry.activeScale;
      box = unionBox(box, {
        x: left + width * originX * (1 - scale),
        y: placements[index].y + height * (1 - scale) / 2,
        width: width * scale,
        height: height * scale
      });
    });
    return { placements, box };
  }

  // node_modules/@braccato/core/dist/engine/stageMotion.js
  var STAGE_MOTION = { durationMs: 380, easing: "cubic-bezier(0.2, 0, 0, 1)" };
  var STAGE_OPACITY_PROPERTY = "--blyrics-stage-opacity";
  var STAGE_FADE_IN_MS = 300;
  var STAGE_FADE_IN_DELAY_MS = 70;
  var STAGE_FADE_OUT_MS = 220;
  var HANDOFF_BLUR = "blur(3px)";
  var STAGE_GAP_EM = 0.32;
  var ELEMENT_NODE = 1;
  var TEXT_NODE = 3;
  var UNMEASURED = { height: 0, left: 0, width: 0, originX: 0 };
  var stageOpacityRegistrations = /* @__PURE__ */ new WeakSet();
  function applyStage(engine, timeS, instant) {
    const container = engine.lyricsContainer;
    if (!container)
      return;
    registerStageOpacity(engine);
    const { elements, items } = stageElements(engine);
    const roles = planStage(items, timeS);
    const key = roles.join(",");
    if (key === engine.stageKey && !instant)
      return;
    engine.stageKey = key;
    const remeasured = engine.stageRemeasured;
    engine.stageRemeasured = false;
    const metrics = elements.map((element) => engine.stageMetrics.get(element) ?? UNMEASURED);
    const geometry = {
      stageHeight: container.clientHeight,
      gap: engine.stageFontSize * STAGE_GAP_EM,
      activeScale: getCSSNumber(engine, container, "--blyrics-active-scale", 1)
    };
    const floorShift = remeasured && engine.stageHeight > 0 ? geometry.stageHeight - engine.stageHeight : 0;
    engine.stageHeight = geometry.stageHeight;
    const previousYs = elements.map((element) => {
      const y2 = engine.stageY.get(element);
      return y2 === void 0 ? null : y2 + floorShift;
    });
    const { placements, box } = layoutStage(roles, items, metrics, previousYs, geometry);
    const moves = prepareStageMoves(engine, elements, roles, placements, metrics, geometry, { remeasured, instant });
    const reduced = engine.window.matchMedia(REDUCED_MOTION_QUERY).matches;
    elements.forEach((element, index) => {
      if (element.dataset.stageRole !== roles[index])
        element.dataset.stageRole = roles[index];
    });
    for (const move of moves)
      placeStageElement(engine, move, instant, reduced);
    if (!sameBox(box, engine.stageBox)) {
      engine.stageBox = box;
      engine.host.onStageLayout?.(box);
    }
  }
  function prepareStageMoves(engine, elements, roles, placements, metrics, geometry, { remeasured, instant }) {
    const moves = [];
    elements.forEach((element, index) => {
      const placement = placements[index];
      const role = element.dataset.stageRole;
      const previousY = engine.stageY.get(element);
      const wasVisible = role !== void 0 && isStageRoleVisible(role);
      const onScreen = placement.visible || element.dataset.stageVisible !== void 0;
      if (remeasured && !instant && onScreen && role === roles[index]) {
        if (previousY !== placement.y)
          snapStageElement(engine, element, placement.y);
        return;
      }
      const unchanged = previousY !== void 0 && wasVisible === placement.visible && (!placement.visible || previousY === placement.y);
      if (unchanged && !instant)
        return;
      const risesFromBelowFloor = role === "queued" && placement.visible;
      moves.push({
        element,
        placement,
        wasVisible,
        fromY: risesFromBelowFloor ? queuedStageY(geometry.stageHeight, metrics[index].height, geometry.gap) : currentTranslateY(engine, element, previousY ?? placement.y),
        fromOpacity: Number(engine.window.getComputedStyle(element).opacity) || 0
      });
    });
    return moves;
  }
  function placeStageElement(engine, { element, placement, wasVisible, fromY, fromOpacity }, instant, reduced) {
    engine.stageMoves.get(element)?.cancel();
    engine.stageFades.get(element)?.cancel();
    engine.stageMoves.set(element, element.animate([{ translate: `0 ${fromY}px` }, { translate: `0 ${placement.y}px` }], {
      duration: instant || reduced ? 0 : STAGE_MOTION.durationMs,
      easing: STAGE_MOTION.easing,
      fill: "forwards"
    }));
    const showing = placement.visible;
    const fadeMs = instant ? 0 : showing ? STAGE_FADE_IN_MS : STAGE_FADE_OUT_MS;
    const delayMs = showing && !instant ? STAGE_FADE_IN_DELAY_MS : 0;
    if (showing)
      element.dataset.stageVisible = "";
    else if (fadeMs === 0)
      delete element.dataset.stageVisible;
    const fade = element.animate([{ [STAGE_OPACITY_PROPERTY]: fromOpacity }, { [STAGE_OPACITY_PROPERTY]: showing ? 1 : 0 }], {
      duration: fadeMs,
      delay: delayMs,
      easing: showing ? "ease-out" : "ease",
      // Backwards fill preserves the sampled opacity during the replacement fade's delay.
      fill: "both"
    });
    if (!showing && fadeMs > 0) {
      fade.onfinish = () => {
        if (engine.stageFades.get(element) === fade)
          delete element.dataset.stageVisible;
      };
    }
    engine.stageFades.set(element, fade);
    engine.stageY.set(element, placement.y);
    engine.stageBlurs.get(element)?.cancel();
    engine.stageBlurs.delete(element);
    if (fadeMs === 0 || reduced || wasVisible === showing)
      return;
    const blurs = showing ? [HANDOFF_BLUR, "none"] : ["none", HANDOFF_BLUR];
    engine.stageBlurs.set(element, element.animate(blurs.map((filter) => ({ filter })), {
      duration: fadeMs,
      delay: showing ? STAGE_FADE_IN_DELAY_MS : 0,
      easing: showing ? "ease-out" : "ease",
      // Add to the theme's filter; release the blur once focused.
      composite: "add",
      fill: showing ? "backwards" : "forwards"
    }));
  }
  function snapStageElement(engine, element, y2) {
    engine.stageMoves.get(element)?.cancel();
    engine.stageMoves.set(element, element.animate([{ translate: `0 ${y2}px` }], { duration: 0, fill: "forwards" }));
    engine.stageY.set(element, y2);
  }
  function registerStageOpacity(engine) {
    const css = engine.window.CSS;
    if (stageOpacityRegistrations.has(engine.window) || typeof css?.registerProperty !== "function")
      return;
    stageOpacityRegistrations.add(engine.window);
    try {
      css.registerProperty({ name: STAGE_OPACITY_PROPERTY, syntax: "<number>", inherits: false, initialValue: "0" });
    } catch (error) {
      engine.host.log("Stage opacity property was already registered", error);
    }
  }
  function measureStage(engine) {
    engine.stageMetrics.clear();
    const container = engine.lyricsContainer;
    if (!container)
      return;
    engine.stageFontSize = Number.parseFloat(engine.window.getComputedStyle(container).fontSize) || 16;
    const range = engine.document.createRange();
    for (const element of stageElements(engine).elements) {
      const style = engine.window.getComputedStyle(element);
      const originX = originXOf(style.textAlign);
      const padding = {
        left: Number.parseFloat(style.paddingLeft) || 0,
        right: Number.parseFloat(style.paddingRight) || 0
      };
      const contentRects = collectContentRects(engine, range, element, contentWidthOf(element, style), []);
      const span = stageTextSpan(element.offsetLeft, element.offsetWidth, element.getBoundingClientRect(), contentRects, padding, originX);
      engine.stageMetrics.set(element, { height: element.offsetHeight, left: span.left, width: span.width, originX });
    }
    forceStageReplan(engine);
    engine.stageRemeasured = true;
  }
  function replaceStageElements(engine, dropped, previousOf) {
    for (const [line, previous] of previousOf)
      carryStageState(engine, previous.lyricElement, line.lyricElement);
    for (const line of dropped)
      forgetStageElement(engine, line.lyricElement);
    forceStageReplan(engine);
  }
  function carryStageState(engine, from, to) {
    const role = from.dataset.stageRole;
    const y2 = engine.stageY.get(from);
    if (role === void 0 || y2 === void 0)
      return;
    to.dataset.stageRole = role;
    if (from.dataset.stageVisible !== void 0)
      to.dataset.stageVisible = "";
    const move = continueAnimation(engine.stageMoves.get(from), to);
    if (move === null) {
      snapStageElement(engine, to, y2);
    } else {
      engine.stageMoves.set(to, move);
      engine.stageY.set(to, y2);
    }
    const visible = isStageRoleVisible(role);
    const fade = continueAnimation(engine.stageFades.get(from), to) ?? to.animate([{ [STAGE_OPACITY_PROPERTY]: visible ? 1 : 0 }], { duration: 0, fill: "forwards" });
    if (!visible) {
      fade.onfinish = () => {
        if (engine.stageFades.get(to) === fade)
          delete to.dataset.stageVisible;
      };
    }
    engine.stageFades.set(to, fade);
    const blur = continueAnimation(engine.stageBlurs.get(from), to);
    if (blur !== null)
      engine.stageBlurs.set(to, blur);
  }
  function forgetStageElement(engine, element) {
    for (const animations of [engine.stageMoves, engine.stageFades, engine.stageBlurs]) {
      animations.get(element)?.cancel();
      animations.delete(element);
    }
    engine.stageY.delete(element);
    engine.stageMetrics.delete(element);
  }
  function resetStage(engine) {
    for (const animations of [engine.stageMoves, engine.stageFades, engine.stageBlurs]) {
      for (const animation of animations.values())
        animation.cancel();
      animations.clear();
    }
    engine.stageMetrics.clear();
    engine.stageY.clear();
    forceStageReplan(engine);
    engine.stageHeight = 0;
    if (engine.stageBox !== null) {
      engine.stageBox = null;
      engine.host.onStageLayout?.(null);
    }
  }
  function currentTranslateY(engine, element, fallback) {
    const y2 = Number.parseFloat(engine.window.getComputedStyle(element).translate.split(" ")[1] ?? "");
    return Number.isFinite(y2) ? y2 : fallback;
  }
  function forceStageReplan(engine) {
    engine.stageKey = "";
  }
  function continueAnimation(animation, element) {
    const effect = animation?.effect;
    if (!animation || typeof effect?.getKeyframes !== "function")
      return null;
    if (animation.playState === "finished" || animation.playState === "idle")
      return null;
    const continued = element.animate(effect.getKeyframes(), { ...effect.getTiming(), composite: effect.composite });
    continued.playbackRate = animation.playbackRate;
    continued.currentTime = animation.currentTime;
    if (animation.playState === "paused")
      continued.pause();
    return continued;
  }
  function stageElements(engine) {
    const elements = [];
    const items = [];
    let lastEnd = 0;
    for (const line of engine.lines) {
      const end = line.time + line.duration;
      lastEnd = Math.max(lastEnd, end);
      elements.push(line.lyricElement);
      items.push({ kind: stageItemKind(line.lyricElement), start: line.time, end });
    }
    const credits = engine.lyricsContainer?.querySelector(`:scope > .${CREDITS_CLASS}`);
    if (credits) {
      elements.push(credits);
      items.push({ kind: "credits", start: lastEnd, end: Number.POSITIVE_INFINITY });
    }
    return { elements, items };
  }
  function stageItemKind(element) {
    if (element.dataset.instrumental === "true")
      return "instrumental";
    if (element.dataset.blank === "true")
      return "blank";
    return "line";
  }
  function isStageRoleVisible(role) {
    return role !== "queued" && role !== "gone";
  }
  function sameBox(a, b2) {
    if (a === null || b2 === null)
      return a === b2;
    return a.x === b2.x && a.y === b2.y && a.width === b2.width && a.height === b2.height;
  }
  function originXOf(align) {
    if (align === "center")
      return 0.5;
    if (align === "right" || align === "end")
      return 1;
    return 0;
  }
  function contentWidthOf(element, style) {
    const padding = (Number.parseFloat(style.paddingLeft) || 0) + (Number.parseFloat(style.paddingRight) || 0);
    return element.clientWidth - padding;
  }
  function fillsWidth(element, contentWidth) {
    return element.offsetWidth >= contentWidth - 1;
  }
  function collectContentRects(engine, range, node, contentWidth, rects) {
    for (const child of node.childNodes) {
      if (child.nodeType === TEXT_NODE) {
        range.selectNodeContents(child);
        rects.push(...range.getClientRects());
        continue;
      }
      if (child.nodeType !== ELEMENT_NODE)
        continue;
      const element = child;
      const style = engine.window.getComputedStyle(element);
      if (style.display === "none")
        continue;
      if (style.display === "contents")
        collectContentRects(engine, range, element, contentWidth, rects);
      else if (style.display.startsWith("inline"))
        rects.push(...element.getClientRects());
      else if (!fillsWidth(element, contentWidth))
        rects.push(element.getBoundingClientRect());
      else
        collectContentRects(engine, range, element, contentWidthOf(element, style), rects);
    }
    return rects;
  }

  // node_modules/@braccato/core/dist/engine/liveViews.js
  var liveEngines = /* @__PURE__ */ new Set();

  // node_modules/@braccato/core/dist/engine/userScroll.js
  var PAUSING_LYRICS_SCROLL_LOG = "Pausing Lyrics Autoscroll Due to User Scroll";
  var USER_SCROLL_RESUME_DELAY_MS = 25e3;
  var UNSYNCED_USER_SCROLL_RESUME_DELAY_MS = 5e3;
  var ENGINE_SCROLL_EVENT_WINDOW_MS = 2e3;
  function resetScrollResume(engine) {
    engine.scrollResumeTime = 0;
  }
  function noteUserScroll(engine, lyricsAreUnsynced) {
    if (lyricsAreUnsynced) {
      if (isPassiveDriftScroll(engine))
        return;
    } else if (engine.skipScrolls > 0) {
      engine.skipScrolls--;
      engine.skipScrollsDecayTimes.shift();
      return;
    }
    dropPendingLineScroll(engine);
    if (engine.host.isLoaderActive())
      return;
    const now = Date.now();
    if (engine.scrollResumeTime < now)
      engine.host.log(PAUSING_LYRICS_SCROLL_LOG);
    engine.scrollResumeTime = now + (lyricsAreUnsynced ? UNSYNCED_USER_SCROLL_RESUME_DELAY_MS : USER_SCROLL_RESUME_DELAY_MS);
    engine.wasUserScrolling = true;
    engine.host.setResumeAffordanceVisible(true);
    engine.lyricsContainer?.classList.add(USER_SCROLLING_CLASS);
  }
  function hasContainerResized(engine, width, height) {
    return width !== engine.lyricWidth || height !== engine.lyricHeight;
  }
  function writeEngineScrollTop(engine, scroller, scrollTop, now) {
    engine.scrollPos = scrollTop;
    const scrollTopBeforeWrite = scroller.scrollTop;
    scroller.scrollTop = scrollTop;
    if (scroller.scrollTop !== scrollTopBeforeWrite)
      noteEngineScrollEvent(engine, now);
  }
  function noteEngineScrollEvent(engine, now) {
    engine.skipScrolls += 1;
    engine.skipScrollsDecayTimes.push(now + ENGINE_SCROLL_EVENT_WINDOW_MS);
  }
  function requestRescroll(engine) {
    engine.wasUserScrolling = true;
  }
  function decaySkipScrolls(engine, now, keepsReserve) {
    const firstLive = engine.skipScrollsDecayTimes.findIndex((time) => time > now);
    const expiredCount = firstLive === -1 ? engine.skipScrollsDecayTimes.length : firstLive;
    engine.skipScrollsDecayTimes = engine.skipScrollsDecayTimes.slice(expiredCount);
    engine.skipScrolls = Math.max(keepsReserve ? 1 : 0, engine.skipScrolls - expiredCount);
  }

  // node_modules/@braccato/core/dist/engine/renderedLines.js
  function clearOnScreenLyrics(engine) {
    if (!engine.lyricsContainer)
      return false;
    engine.lyricsContainer.replaceChildren();
    resetStage(engine);
    return true;
  }
  function getRenderedLines(engine) {
    return engine.lines;
  }
  function getRenderedSyncType(engine) {
    return engine.syncType;
  }
  function clearLyrics(engine) {
    engine.scrollPos = -1;
    dropPendingLineScroll(engine);
    stopAllElementMotion(engine);
    clearVisibleLyricWillChange(engine);
    engine.lineCullObserver?.disconnect();
    engine.lineCullObserver = null;
    clearOffscreenLineCulling(engine);
    for (const line of engine.lines) {
      resetLineAnimationState(line);
      line.isSelected = false;
    }
    engine.skipScrollsDecayTimes = [];
    engine.lastScrollElements = [];
    engine.pinnedScrollLine = null;
    engine.lastScrollDebugContext.activeElms = [];
    engine.lastScrollDebugContext.centers = [];
    engine.passiveScrollAccumulatedTime = 0;
    engine.passiveLastWallTime = 0;
    engine.passiveScrollTop = null;
    stopPassiveScrollLoop(engine);
    engine.lines = [];
    engine.cachedFooterItem = null;
    engine.cachedCreditsItem = null;
    engine.creditsFocused = false;
    engine.lyricsContainer = null;
    engine.waveAnimationPool.length = 0;
    resetStage(engine);
  }
  function replaceRenderedLines(engine, lines, dropped, previousOf) {
    for (const [line, previous] of previousOf)
      carrySelection(line, previous);
    dropPendingLineScroll(engine);
    const droppedElements = new Set(dropped.map((line) => line.lyricElement));
    for (const element of droppedElements)
      stopElementMotion(engine, element);
    for (const line of dropped) {
      resetLineAnimationState(line);
      line.isSelected = false;
      engine.visibleWillChangeElements.delete(line.lyricElement);
      engine.culledLineElements.delete(line.lyricElement);
    }
    const successorOf = /* @__PURE__ */ new Map();
    for (const [line, previous] of previousOf)
      successorOf.set(previous, line);
    const carry = (line) => successorOf.get(line) ?? (droppedElements.has(line.lyricElement) ? null : line);
    const carryAll = (from) => from.map(carry).filter((line) => line !== null);
    engine.lastScrollElements = carryAll(engine.lastScrollElements);
    engine.lastScrollDebugContext.activeElms = carryAll(engine.lastScrollDebugContext.activeElms);
    engine.pinnedScrollLine = engine.pinnedScrollLine === null ? null : carry(engine.pinnedScrollLine);
    engine.lines = lines;
    if (engine.layout === "stage")
      replaceStageElements(engine, dropped, previousOf);
  }
  function carrySelection(line, previous) {
    line.isScrolled = previous.isScrolled;
    line.isSelected = previous.isSelected;
    togglePartClass(line, CURRENT_LYRICS_CLASS, previous.lyricElement.classList.contains(CURRENT_LYRICS_CLASS));
    togglePartClass(line, ANIMATING_CLASS, previous.lyricElement.classList.contains(ANIMATING_CLASS));
  }
  function settleSwappedLines(engine, before, scrollTopBefore) {
    const container = engine.lyricsContainer;
    const scroller = engine.host.getScrollElement();
    if (container === null || scroller === null || engine.layout === "stage")
      return;
    const now = Date.now();
    const followed = followedLine(engine, before, scrollTopBefore, now);
    const followedWas = followed === void 0 ? void 0 : before.get(followed)?.position;
    if (followed !== void 0 && followedWas !== void 0 && isMeasured(followedWas) && isMeasured(followed.position)) {
      const moved = followed.position - followedWas;
      if (Math.abs(moved) >= DECORATION_MIN_SHIFT_PX)
        scroller.scrollTop = scrollTopBefore + moved;
    }
    const appliedShift = scroller.scrollTop - scrollTopBefore;
    if (appliedShift !== 0) {
      noteEngineScrollEvent(engine, now);
      if (engine.scrollPos >= 0)
        engine.scrollPos += appliedShift;
    }
    if (!decorationSlideAllowed(engine, container))
      return;
    for (const line of engine.lines) {
      const was = before.get(line);
      if (was === void 0 || !isMeasured(was.position) || !isMeasured(line.position))
        continue;
      const onScreenShift = was.position + was.motionOffset - line.position + appliedShift;
      if (Math.abs(onScreenShift) >= DECORATION_MIN_SHIFT_PX)
        slideElementBy(engine, line.lyricElement, onScreenShift);
    }
  }
  function followedLine(engine, before, scrollTopBefore, now) {
    const readerOwnsScroll = engine.scrollResumeTime > now;
    if (readerOwnsScroll) {
      return engine.lines.find((line) => {
        const was = before.get(line);
        return was !== void 0 && was.position + was.height > scrollTopBefore;
      });
    }
    return engine.lastScrollElements.findLast((line) => before.has(line)) ?? engine.lines.find((line) => before.has(line) && line.isScrolled);
  }
  function isMeasured(position) {
    return position >= 0;
  }

  // node_modules/@braccato/core/dist/engine/scrollViewport.js
  var TARGET_SCROLL_POSITION_RATIO = registerThemeSetting("blyrics-target-scroll-pos-ratio", 0.37);
  var NO_SCROLL_INSETS = { top: 0, bottom: 0 };
  function getTargetScrollRatio(engine, lyricsElement) {
    const themed = Number.parseFloat(getCSSValue(engine, lyricsElement, "--blyrics-target-scroll-pos-ratio", ""));
    return Number.isFinite(themed) ? clamp(themed, 0, 1) : TARGET_SCROLL_POSITION_RATIO.getNumberValue();
  }
  function setupTabRendererObserver(engine, element) {
    engine.tabRendererResizeObserver?.disconnect();
    engine.tabRendererResizeObserver = new engine.window.ResizeObserver(() => {
      dropPendingLineScroll(engine);
      if (element.isConnected)
        measureScrollViewport(engine, element);
    });
    engine.tabRendererResizeObserver.observe(element);
    engine.observedTabRenderer = element;
    measureScrollViewport(engine, element);
  }
  function measureScrollViewport(engine, element) {
    const height = element.getBoundingClientRect().height;
    const { scrollPaddingTop, scrollPaddingBottom } = engine.window.getComputedStyle(element);
    engine.cachedTabRendererHeight = height;
    engine.cachedScrollInsets = resolveScrollInsets(scrollPaddingTop, scrollPaddingBottom, height);
  }
  function resolveScrollInsets(scrollPaddingTop, scrollPaddingBottom, viewportHeight) {
    const top = resolveScrollInset(scrollPaddingTop, viewportHeight);
    const bottom = resolveScrollInset(scrollPaddingBottom, viewportHeight);
    const leavesABand = top + bottom < viewportHeight;
    return leavesABand ? { top, bottom } : NO_SCROLL_INSETS;
  }
  function resolveScrollInset(value, viewportHeight) {
    const amount = Number.parseFloat(value);
    if (!Number.isFinite(amount) || amount <= 0)
      return 0;
    return value.trim().endsWith("%") ? viewportHeight * amount / 100 : amount;
  }
  function findScrollAnchor(sungLines, scrollTime) {
    const latestRunning = sungLines.findLast((line) => line.time <= scrollTime && scrollTime < line.time + line.duration);
    return latestRunning ?? sungLines.findLast((line) => line.time <= scrollTime) ?? sungLines[0];
  }
  function computeActiveLinesScrollTop(sungLines, anchor, viewportHeight, insets, targetOffset) {
    const first = sungLines[0];
    const last = sungLines[sungLines.length - 1];
    const visibleBottom = viewportHeight - insets.bottom;
    const clampToLineBounds = (scrollTop, line) => Math.min(Math.max(scrollTop, line.position + line.height - visibleBottom), line.position - insets.top);
    const averageCentre = sungLines.reduce((total, line) => total + line.position + line.height / 2, 0) / sungLines.length;
    const showingLast = clampToLineBounds(averageCentre - targetOffset, last);
    const showingFirstTop = Math.min(showingLast, first.position - insets.top);
    return {
      scrollTop: clampToLineBounds(showingFirstTop, anchor),
      overflowsBand: last.position + last.height - first.position > visibleBottom - insets.top
    };
  }
  function computeScrollPadding(measurements) {
    const { viewportHeight, targetScrollRatio, lastLineCentre } = measurements;
    const contentHeight = measurements.contentHeightWithoutBottomPadding;
    const belowTarget = viewportHeight * (1 - targetScrollRatio);
    const top = Math.max(0, viewportHeight * targetScrollRatio - measurements.firstLineHeight / 2);
    const lastLineAtTarget = (lastLineCentre === null ? viewportHeight : lastLineCentre + belowTarget) - contentHeight;
    const fillsViewport = viewportHeight - contentHeight;
    const unrenderedFloor = belowTarget - (measurements.footerHeight + measurements.lastLineHeight / 2);
    const bottom = Math.max(lastLineAtTarget, fillsViewport, unrenderedFloor, 0);
    return { top, bottom: Math.ceil(bottom) };
  }
  function applyScrollPadding(engine) {
    const lyricsElement = engine.lyricsContainer;
    const scroller = engine.host.getScrollElement();
    if (!lyricsElement || !scroller)
      return;
    if (hasNoLyricsPlaceholder(engine)) {
      setScrollPadding(engine, lyricsElement, { top: 0, bottom: 0 });
      return;
    }
    const bounds = (element) => element ? getRelativeLayoutBounds(lyricsElement, element) : null;
    const child = (className) => lyricsElement.querySelector(`:scope > .${className}`);
    const lines = lyricsElement.querySelectorAll(`:scope > .${LINE_CLASS}`);
    const creditsBounds = bounds(child(CREDITS_CLASS));
    const lastTargetBounds = creditsBounds && creditsBounds.height > 0 ? creditsBounds : bounds(lines[lines.length - 1] ?? null);
    const currentBottomPadding = Number.parseFloat(engine.window.getComputedStyle(lyricsElement).paddingBottom) || 0;
    setScrollPadding(engine, lyricsElement, computeScrollPadding({
      viewportHeight: scroller.getBoundingClientRect().height,
      targetScrollRatio: getTargetScrollRatio(engine, lyricsElement),
      contentHeightWithoutBottomPadding: Math.max(0, lyricsElement.scrollHeight - currentBottomPadding),
      firstLineHeight: bounds(lines[0] ?? null)?.height ?? 0,
      lastLineCentre: lastTargetBounds ? lastTargetBounds.y + lastTargetBounds.height / 2 : null,
      lastLineHeight: lastTargetBounds?.height ?? 0,
      footerHeight: bounds(child(FOOTER_CLASS))?.height ?? 0
    }));
  }
  function setScrollPadding(engine, lyricsElement, { top, bottom }) {
    const rootStyle = engine.document.documentElement.style;
    rootStyle.setProperty("--blyrics-padding-top", `${top}px`);
    rootStyle.setProperty("--blyrics-padding-bottom", `${bottom}px`);
    lyricsElement.style.setProperty("padding-bottom", `${bottom}px`);
  }

  // node_modules/@braccato/core/dist/engine/glow.js
  var HALF_8BIT_ALPHA_STEP = 0.5 / 255;
  function resolveGlowFilter(engine, lyricsElement, end, defaultRadius) {
    const override = getCSSValue(engine, lyricsElement, `--blyrics-highlight-glow-filter-${end}`, "");
    if (override)
      return override;
    const radius = getCSSValue(engine, lyricsElement, `--blyrics-highlight-glow-radius-${end}`, defaultRadius);
    return `drop-shadow(0 0 ${radius} var(--blyrics-glow-color))`;
  }
  function isGlowRestingInvisible(glowTo) {
    const value = glowTo.trim();
    if (value === "" || value === "none")
      return true;
    const engineDropShadow = value.match(/^drop-shadow\(\s*0\s+0\s+(\S+)\s+var\(--blyrics-glow-color\)\)$/);
    return engineDropShadow ? Number.parseFloat(engineDropShadow[1]) === 0 : false;
  }
  function suppressInvisibleWordGlows(engine, line, config) {
    const containerGlowShows = config.highlight.glowContainerAlpha >= HALF_8BIT_ALPHA_STEP;
    if (containerGlowShows) {
      for (const part of line.parts)
        part.glowSuppressed = false;
      return;
    }
    for (const part of line.parts) {
      const color = engine.window.getComputedStyle(part.highlightElement).getPropertyValue("--blyrics-glow-color");
      const alpha = parseColorAlpha(color) ?? 1;
      part.glowSuppressed = alpha < HALF_8BIT_ALPHA_STEP;
    }
  }
  function parseColorAlpha(value) {
    const color = value.trim().toLowerCase();
    if (color === "")
      return null;
    if (color === "transparent")
      return 0;
    const slashAlpha = color.match(/\/\s*([0-9]*\.?[0-9]+%?)\s*\)\s*$/);
    if (slashAlpha)
      return alphaToken(slashAlpha[1]);
    const commaAlpha = color.match(/^(?:rgba|hsla)\([^)]*,\s*([0-9]*\.?[0-9]+%?)\s*\)$/);
    if (commaAlpha)
      return alphaToken(commaAlpha[1]);
    const hexWithAlpha = color.match(/^#([0-9a-f]{4}|[0-9a-f]{8})$/);
    if (hexWithAlpha) {
      const digits = hexWithAlpha[1];
      const alphaHex = digits.length === 8 ? digits.slice(6) : digits.slice(3).repeat(2);
      return Number.parseInt(alphaHex, 16) / 255;
    }
    const opaqueFunction = /^(?:rgb|hsl|hwb|lab|lch|oklab|oklch|color)\(/.test(color);
    const opaqueHex = /^#(?:[0-9a-f]{3}|[0-9a-f]{6})$/.test(color);
    const namedColor = /^[a-z]+$/.test(color);
    return opaqueFunction || opaqueHex || namedColor ? 1 : null;
  }
  function alphaToken(token) {
    const value = token.endsWith("%") ? Number.parseFloat(token) / 100 : Number.parseFloat(token);
    return clamp(value, 0, 1);
  }

  // node_modules/@braccato/core/dist/instrumental.js
  var INSTRUMENTAL_WAVE_PATH_HIGH = "M -4 3 Q 1 2 5 3 Q 10 4 14 3 Q 18 2 22 3 Q 26 4 30 3 L 30 4 L -4 4 Z";
  var INSTRUMENTAL_WAVE_PATH_LOW = "M -4 3 Q 1 4 5 3 Q 10 2 14 3 Q 18 4 22 3 Q 26 2 30 3 L 30 4 L -4 4 Z";
  var nextInstrumentalId = 0;
  function createInstrumentalElement(doc, container, durationMs) {
    container.classList.add("blyrics--instrumental");
    container.style.setProperty("--blyrics-duration", `${durationMs}ms`);
    const svgNS = "http://www.w3.org/2000/svg";
    const svg = doc.createElementNS(svgNS, "svg");
    svg.classList.add("blyrics--instrumental-icon");
    svg.setAttribute("viewBox", "0 0 24 24");
    const defs = doc.createElementNS(svgNS, "defs");
    const idSuffix = nextInstrumentalId++;
    const filterId = `blyrics-glow-${idSuffix}`;
    const clipId = `blyrics-wave-clip-${idSuffix}`;
    const filter = doc.createElementNS(svgNS, "filter");
    filter.setAttribute("id", filterId);
    filter.setAttribute("x", "-100%");
    filter.setAttribute("y", "-100%");
    filter.setAttribute("width", "300%");
    filter.setAttribute("height", "300%");
    const feGaussianBlur = doc.createElementNS(svgNS, "feGaussianBlur");
    feGaussianBlur.setAttribute("in", "SourceGraphic");
    feGaussianBlur.setAttribute("stdDeviation", "5");
    feGaussianBlur.setAttribute("result", "blur");
    filter.appendChild(feGaussianBlur);
    const feColorMatrix = doc.createElementNS(svgNS, "feColorMatrix");
    feColorMatrix.setAttribute("in", "blur");
    feColorMatrix.setAttribute("type", "matrix");
    feColorMatrix.setAttribute("values", "1 0 0 0 0  0 1 0 0 0  0 0 1 0 0  0 0 0 0.6 0");
    feColorMatrix.setAttribute("result", "fadedBlur");
    filter.appendChild(feColorMatrix);
    const feMerge = doc.createElementNS(svgNS, "feMerge");
    const feMergeNode1 = doc.createElementNS(svgNS, "feMergeNode");
    feMergeNode1.setAttribute("in", "fadedBlur");
    feMerge.appendChild(feMergeNode1);
    const feMergeNode2 = doc.createElementNS(svgNS, "feMergeNode");
    feMergeNode2.setAttribute("in", "SourceGraphic");
    feMerge.appendChild(feMergeNode2);
    filter.appendChild(feMerge);
    defs.appendChild(filter);
    const clipPath = doc.createElementNS(svgNS, "clipPath");
    clipPath.setAttribute("id", clipId);
    clipPath.classList.add("blyrics--wave-clip");
    const waveRect = doc.createElementNS(svgNS, "path");
    waveRect.classList.add("blyrics--wave-rect");
    waveRect.setAttribute("d", "M -4 3.9 L 30 3.9 L 30 30 L -4 30 Z");
    clipPath.appendChild(waveRect);
    const wavePath = doc.createElementNS(svgNS, "path");
    wavePath.classList.add("blyrics--wave-path");
    wavePath.setAttribute("d", INSTRUMENTAL_WAVE_PATH_HIGH);
    clipPath.appendChild(wavePath);
    defs.appendChild(clipPath);
    svg.appendChild(defs);
    const bgPath = doc.createElementNS(svgNS, "path");
    bgPath.classList.add("blyrics--instrumental-bg");
    bgPath.setAttribute("d", "M10 21q-1.65 0-2.825-1.175T6 17t1.175-2.825T10 13q.575 0 1.063.138t.937.412V4q0-.425.288-.712T13 3h4q.425 0 .713.288T18 4v2q0 .425-.288.713T17 7h-3v10q0 1.65-1.175 2.825T10 21");
    svg.appendChild(bgPath);
    const g = doc.createElementNS(svgNS, "g");
    g.setAttribute("filter", `url(#${filterId})`);
    const fillPath = doc.createElementNS(svgNS, "path");
    fillPath.classList.add("blyrics--instrumental-fill");
    fillPath.setAttribute("clip-path", `url(#${clipId})`);
    fillPath.setAttribute("d", "M10 21q-1.65 0-2.825-1.175T6 17t1.175-2.825T10 13q.575 0 1.063.138t.937.412V4q0-.425.288-.712T13 3h4q.425 0 .713.288T18 4v2q0 .425-.288.713T17 7h-3v10q0 1.65-1.175 2.825T10 21");
    if (imageHighlights.getBooleanValue()) {
      fillPath.classList.remove("blyrics--instrumental-fill");
      fillPath.classList.add("blyrics-instrumental-color");
      const fill = doc.createElementNS(svgNS, "g");
      fill.classList.add("blyrics--instrumental-fill");
      fill.appendChild(fillPath);
      const shapeId = `${clipId}-image-shape`;
      const shape = doc.createElementNS(svgNS, "clipPath");
      shape.setAttribute("id", shapeId);
      const shapePath = doc.createElementNS(svgNS, "path");
      shapePath.setAttribute("d", fillPath.getAttribute("d"));
      shape.appendChild(shapePath);
      defs.appendChild(shape);
      const silhouette = doc.createElementNS(svgNS, "g");
      silhouette.setAttribute("clip-path", `url(#${shapeId})`);
      const wave = doc.createElementNS(svgNS, "g");
      wave.setAttribute("clip-path", `url(#${clipId})`);
      const image = doc.createElementNS(svgNS, "image");
      image.classList.add("blyrics-instrumental-image");
      image.setAttribute("x", "0");
      image.setAttribute("y", "0");
      image.setAttribute("width", "24");
      image.setAttribute("height", "24");
      image.setAttribute("preserveAspectRatio", "none");
      wave.appendChild(image);
      silhouette.appendChild(wave);
      fill.appendChild(silhouette);
      g.appendChild(fill);
      filter.setAttribute("color-interpolation-filters", "sRGB");
      feGaussianBlur.setAttribute("stdDeviation", "1");
      filter.removeChild(feColorMatrix);
      feMergeNode1.setAttribute("in", "blur");
    } else {
      g.appendChild(fillPath);
    }
    svg.appendChild(g);
    container.appendChild(svg);
    return container;
  }

  // node_modules/@braccato/core/dist/engine/animationTiming.js
  var songClockTracks = /* @__PURE__ */ new WeakMap();
  function seekAnimation(engine, animation, timeMs) {
    const rate = animation.playbackRate;
    if (!engine.lastTickOptions?.isPlaying || typeof animation.timeline?.currentTime !== "number" || rate === 0) {
      animation.currentTime = timeMs;
      return;
    }
    animation.startTime = timelineNow2(animation) - timeMs / rate;
  }
  function timelineNow2(animation) {
    const target = animation.effect?.target;
    return target?.ownerDocument.defaultView?.performance.now() ?? performance.now();
  }
  function liveCurrentTimeMs(animation) {
    const startTimeMs = animation.startTime;
    if (animation.playState === "running" && typeof startTimeMs === "number") {
      return (timelineNow2(animation) - startTimeMs) * animation.playbackRate;
    }
    return timingValueToMs(animation.currentTime);
  }
  function followSongClock(engine, animation, track) {
    songClockTracks.set(animation, {
      ...track,
      appliedTimingOffsetMs: track.appliedTimingOffsetMs ?? engine.learnedAnimationTimingOffsetMs
    });
    animation.playbackRate = engine.playbackRate;
    return animation;
  }
  function mirrorHighlightAnimations(part, animations) {
    const target = part.sweepContext?.host;
    if (!target)
      return [];
    const mirrors = [];
    for (const animation of animations) {
      const effect = animation.effect;
      if (!effect || effect.target !== part.highlightElement)
        continue;
      const mirror = target.animate(effect.getKeyframes(), effect.getTiming());
      mirror.playbackRate = animation.playbackRate;
      if (animation.playState === "running" && animation.startTime !== null)
        mirror.startTime = animation.startTime;
      else
        mirror.currentTime = animation.currentTime;
      const track = songClockTracks.get(animation);
      if (track)
        songClockTracks.set(mirror, { ...track, skipDriftSample: true });
      mirrors.push(mirror);
    }
    return mirrors;
  }
  function applyPlaybackRateToRunningAnimations(engine) {
    const followRate = (animations) => {
      for (const animation of animations) {
        if (songClockTracks.has(animation))
          animation.playbackRate = engine.playbackRate;
      }
    };
    for (const line of engine.lines) {
      followRate(line.animations);
      for (const part of line.parts)
        followRate(part.animations);
    }
  }
  function correctedAnimationTimeMs(targetTimeMs, appliedTimingOffsetMs, maxTimeMs) {
    const scheduledTimeMs2 = targetTimeMs - appliedTimingOffsetMs;
    return maxTimeMs === void 0 ? scheduledTimeMs2 : Math.min(scheduledTimeMs2, maxTimeMs);
  }
  function correctedWrappedAnimationTimeMs(targetTimeMs, appliedTimingOffsetMs, wrapDurationMs) {
    return positiveModulo(targetTimeMs - appliedTimingOffsetMs, wrapDurationMs);
  }
  function correctedScrollTimeS(engine, lyricTimeS) {
    return lyricTimeS - engine.learnedAnimationTimingOffsetMs / 1e3;
  }
  function largestDriftSample(line, lyricTimeS) {
    let largest = accumulateLargestDriftSample(line, lyricTimeS, null);
    for (const part of line.parts)
      largest = accumulateLargestDriftSample(part, lyricTimeS, largest);
    return largest;
  }
  function accumulateLargestDriftSample(part, lyricTimeS, largest) {
    for (const animation of part.animations) {
      const sample = driftSample(part, animation, lyricTimeS);
      if (sample && (!largest || Math.abs(sample.offsetMs) > Math.abs(largest.offsetMs)))
        largest = sample;
    }
    return largest;
  }
  function driftSample(part, animation, lyricTimeS) {
    const track = songClockTracks.get(animation);
    if (!track || track.skipDriftSample || animation.playState === "idle")
      return null;
    const rawActualTimeMs = liveCurrentTimeMs(animation);
    if (rawActualTimeMs === null)
      return null;
    const expectedTimeMs = normalizedTimeMs(animation, (lyricTimeS - part.time) * 1e3 + track.offsetMs, track);
    const actualTimeMs = normalizedTimeMs(animation, rawActualTimeMs, track);
    if (expectedTimeMs === null || actualTimeMs === null)
      return null;
    const wrapDurationMs = track.wrapDurationMs ?? 0;
    const offsetMs = wrapDurationMs > 0 ? wrappedOffsetMs(actualTimeMs, expectedTimeMs, wrapDurationMs) : actualTimeMs - expectedTimeMs;
    return {
      actualTimeMs,
      appliedTimingOffsetMs: track.appliedTimingOffsetMs,
      biasOffsetMs: offsetMs + track.appliedTimingOffsetMs,
      expectedTimeMs,
      offsetMs,
      playState: animation.playState
    };
  }
  function normalizedTimeMs(animation, timeMs, track) {
    if (!Number.isFinite(timeMs) || timeMs < 0)
      return null;
    if (track.wrapDurationMs && track.wrapDurationMs > 0)
      return positiveModulo(timeMs, track.wrapDurationMs);
    const endTimeMs = timingValueToMs(animation.effect?.getComputedTiming().endTime);
    return endTimeMs !== null && Number.isFinite(endTimeMs) ? Math.min(timeMs, endTimeMs) : timeMs;
  }
  function wrappedOffsetMs(actualTimeMs, expectedTimeMs, wrapDurationMs) {
    return positiveModulo(actualTimeMs - expectedTimeMs + wrapDurationMs / 2, wrapDurationMs) - wrapDurationMs / 2;
  }
  function timingValueToMs(value) {
    if (typeof value === "number")
      return Number.isFinite(value) || value === Number.POSITIVE_INFINITY ? value : null;
    if (typeof value === "string") {
      const durationMs = toMs(value);
      return durationMs > 0 ? durationMs : null;
    }
    const numeric = value;
    if (typeof numeric?.to !== "function")
      return null;
    try {
      const ms = numeric.to("ms").value;
      return typeof ms === "number" && Number.isFinite(ms) ? ms : null;
    } catch {
      return null;
    }
  }

  // node_modules/@braccato/core/dist/engine/instrumentalAnimations.js
  var FILL_SELECTOR = ".blyrics--instrumental-fill";
  var WAVE_CLIP_SELECTOR = ".blyrics--wave-clip";
  var WAVE_PATH_SELECTOR = ".blyrics--wave-path";
  var INSTANT_MS = 1;
  var INSTRUMENTAL_WAVE_PATH_HIGH_FALLBACK = `path("${INSTRUMENTAL_WAVE_PATH_HIGH}")`;
  var INSTRUMENTAL_WAVE_PATH_LOW_FALLBACK = `path("${INSTRUMENTAL_WAVE_PATH_LOW}")`;
  function startInstrumentalAnimations(engine, line, config, lyricTimeS, appliedTimingOffsetMs) {
    const elapsedMs = (lyricTimeS - line.time) * 1e3;
    const lineDurationMs = Math.max(line.duration * 1e3, 1);
    const enabled = config.enabled.instrumental;
    const { instrumental } = config;
    const followSong2 = (animation, currentTimeMs, wrapDurationMs) => {
      if (!animation)
        return;
      followSongClock(engine, animation, { appliedTimingOffsetMs, offsetMs: 0, wrapDurationMs });
      seekAnimation(engine, animation, currentTimeMs);
    };
    const scheduled = (durationMs) => correctedAnimationTimeMs(elapsedMs, appliedTimingOffsetMs, durationMs);
    const fillFadeMs = enabled ? instrumental.fillFadeDurationMs : INSTANT_MS;
    const fillFade = animateChild(line, FILL_SELECTOR, [{ opacity: 0 }, { opacity: 1 }], {
      duration: fillFadeMs,
      easing: enabled ? instrumental.fillFadeEasing : "linear",
      fill: "forwards"
    });
    followSong2(fillFade, scheduled(fillFadeMs));
    if (!enabled)
      return;
    const travel = (selector, from, to, easing) => animateChild(line, selector, [{ transform: from }, { transform: to }], {
      duration: lineDurationMs,
      easing,
      fill: "both"
    });
    followSong2(travel(WAVE_CLIP_SELECTOR, instrumental.fillFrom, instrumental.fillTo, instrumental.fillEasing), scheduled(lineDurationMs));
    followSong2(travel(WAVE_PATH_SELECTOR, instrumental.waveFrom, instrumental.waveTo, instrumental.waveEasing), scheduled(lineDurationMs));
    const oscillationMs = instrumental.waveOscillationDurationMs;
    const oscillation = animateChild(line, WAVE_PATH_SELECTOR, [{ d: instrumental.wavePathHigh }, { d: instrumental.wavePathLow, offset: 0.5 }, { d: instrumental.wavePathHigh }], { duration: oscillationMs, easing: instrumental.waveOscillationEasing, iterations: Infinity });
    const wrapMs = Math.max(oscillationMs, 1);
    followSong2(oscillation, correctedWrappedAnimationTimeMs(elapsedMs, appliedTimingOffsetMs, wrapMs), oscillationMs);
  }
  function startInstrumentalExitAnimations(line, config, lyricTimeS) {
    if (lyricTimeS < line.time)
      return;
    const fades = config.enabled.instrumental && config.enabled.highlightFade;
    animateChild(line, FILL_SELECTOR, [{ opacity: 1 }, { opacity: 0 }], {
      duration: fades ? config.highlight.fadeOutDurationMs : INSTANT_MS,
      easing: config.enabled.instrumental ? config.highlight.fadeOutEasing : "linear",
      fill: "none"
    });
  }
  function animateChild(line, selector, keyframes, options) {
    const element = line.lyricElement.querySelector(selector);
    if (!element)
      return null;
    const animation = element.animate(keyframes, options);
    line.animations.push(animation);
    return animation;
  }

  // node_modules/@braccato/core/dist/engine/animationConfig.js
  var EARLY_SCROLL_CONSIDER = registerThemeSetting("blyrics-early-scroll-consider-s", 0.54);
  var DEFAULT_SCROLL_EASING = "cubic-bezier(0.86, 0, 0.2, 1)";
  function getAnimationSettings(engine, lyricsElement) {
    engine.cachedAnimationSettings ??= {
      config: readAnimationConfig(engine, lyricsElement),
      scrollTiming: { earlyScrollConsiderS: Math.max(0, EARLY_SCROLL_CONSIDER.getNumberValue()) }
    };
    return engine.cachedAnimationSettings;
  }
  function readAnimationConfig(engine, lyricsElement) {
    const css = createThemeReader(engine, lyricsElement);
    const glowFrom = resolveGlowFilter(engine, lyricsElement, "from", "0.8rem");
    const glowTo = resolveGlowFilter(engine, lyricsElement, "to", "0");
    return {
      enabled: {
        lineScale: css.flag("--blyrics-animate-line-scale", true),
        wordWobble: css.flag("--blyrics-animate-word-wobble", true),
        highlightSwipe: css.flag("--blyrics-animate-highlight-swipe", true),
        highlightGlow: css.flag("--blyrics-animate-highlight-glow", true),
        highlightFade: css.flag("--blyrics-animate-highlight-fade", true),
        scroll: css.flag("--blyrics-animate-scroll", true),
        instrumental: css.flag("--blyrics-animate-instrumental", true)
      },
      line: {
        durationMs: css.durationMs("--blyrics-scale-transition-duration", "0.166s"),
        enterEasing: css.string("--blyrics-line-enter-easing", "ease"),
        exitEasing: css.string("--blyrics-line-exit-easing", "ease"),
        enterFrom: css.string("--blyrics-line-enter-transform-from", "scale(var(--blyrics-scale))"),
        enterTo: css.string("--blyrics-line-enter-transform-to", "scale(var(--blyrics-active-scale))"),
        exitFrom: css.string("--blyrics-line-exit-transform-from", "scale(var(--blyrics-active-scale))"),
        exitTo: css.string("--blyrics-line-exit-transform-to", "scale(var(--blyrics-scale))")
      },
      highlight: {
        fadeInDurationMs: css.durationMs("--blyrics-lyric-highlight-fade-in-duration", "0.33s"),
        fadeOutDurationMs: css.durationMs("--blyrics-lyric-highlight-fade-out-duration", "0.5s"),
        fadeInEasing: css.string("--blyrics-lyric-highlight-fade-in-easing", "ease"),
        fadeOutEasing: css.string("--blyrics-lyric-highlight-fade-out-easing", "ease"),
        swipeEasing: css.string("--blyrics-highlight-swipe-easing", "linear"),
        swipeStartFrom: css.string("--blyrics-highlight-swipe-start-from", "-0.2"),
        swipeEndFrom: css.string("--blyrics-highlight-swipe-end-from", "-0.1"),
        swipeStartTo: css.string("--blyrics-highlight-swipe-start-to", "1.4"),
        swipeEndTo: css.string("--blyrics-highlight-swipe-end-to", "1.5"),
        glowFrom,
        glowTo,
        glowDurationRatio: css.number("--blyrics-highlight-glow-duration-ratio", 1.2),
        glowMinDurationMs: css.durationMs("--blyrics-highlight-glow-min-duration", "1.2s"),
        glowEasing: css.string("--blyrics-highlight-glow-easing", "ease"),
        glowContainerAlpha: parseColorAlpha(css.string("--blyrics-glow-color", "")) ?? 1,
        glowRestingInvisible: isGlowRestingInvisible(glowTo)
      },
      word: {
        wobbleDurationMs: css.durationMs("--blyrics-wobble-duration", "1s"),
        wobbleEasing: css.string("--blyrics-word-wobble-easing", "ease"),
        wobblePeakEasing: css.string("--blyrics-word-wobble-peak-easing", "ease-in-out"),
        wobbleEndEasing: css.string("--blyrics-word-wobble-end-easing", "ease-out"),
        wobbleFrom: css.string("--blyrics-word-wobble-transform-from", "scaleX(1)"),
        wobblePeak: css.string("--blyrics-word-wobble-transform-peak", "translateX(0.05em) scaleX(1.025)"),
        wobbleSettle: css.string("--blyrics-word-wobble-transform-settle", "translateX(0) scaleX(1)"),
        wobbleTo: css.string("--blyrics-word-wobble-transform-to", "scaleX(1)"),
        wobblePeakOffset: css.fraction("--blyrics-word-wobble-peak-offset", 0.125),
        wobbleSettleOffset: css.fraction("--blyrics-word-wobble-settle-offset", 0.75)
      },
      letterWave: {
        transform: css.string("--blyrics-letter-wave-transform", "translateY(-0.06em)"),
        settle: css.string("--blyrics-letter-wave-settle", "translateY(-0.05em)"),
        emphasisScale: css.string("--blyrics-letter-wave-emphasis-scale", "1.08"),
        durationMs: css.durationMs("--blyrics-letter-wave-duration", "0.9s"),
        riseEasing: css.string("--blyrics-letter-wave-rise-easing", "ease-in-out"),
        fallEasing: css.string("--blyrics-letter-wave-fall-easing", "ease-in-out")
      },
      instrumental: {
        fillFadeDurationMs: css.durationMs("--blyrics-instrumental-fill-fade-duration", "150ms"),
        fillFadeEasing: css.string("--blyrics-instrumental-fill-fade-easing", "ease"),
        fillFrom: css.string("--blyrics-instrumental-fill-transform-from", "translateY(78%)"),
        fillTo: css.string("--blyrics-instrumental-fill-transform-to", "translateY(-4%)"),
        fillEasing: css.string("--blyrics-instrumental-fill-easing", "linear"),
        waveFrom: css.string("--blyrics-instrumental-wave-transform-from", "scaleY(1.2)"),
        waveTo: css.string("--blyrics-instrumental-wave-transform-to", "scaleY(0.0001)"),
        waveEasing: css.string("--blyrics-instrumental-wave-easing", "ease-in"),
        wavePathHigh: css.string("--blyrics-instrumental-wave-path-high", INSTRUMENTAL_WAVE_PATH_HIGH_FALLBACK),
        wavePathLow: css.string("--blyrics-instrumental-wave-path-low", INSTRUMENTAL_WAVE_PATH_LOW_FALLBACK),
        waveOscillationDurationMs: css.durationMs("--blyrics-instrumental-wave-oscillation-duration", "1.25s"),
        waveOscillationEasing: css.string("--blyrics-instrumental-wave-oscillation-easing", "ease-in-out")
      },
      lineScroll: {
        easing: css.string("--blyrics-lyric-scroll-timing-function", DEFAULT_SCROLL_EASING),
        differentialEffects: !engine.window.matchMedia(REDUCED_MOTION_QUERY).matches
      }
    };
  }

  // node_modules/@braccato/core/dist/engine/debugOverlay.js
  var DEBUG_OVERLAY_ENABLED = registerThemeSetting("blyrics-debug-renderer", false);
  var GUIDE_START_X = 40;
  var GUIDE_END_X = 1e3;
  var LAST_SCROLL_COLUMN_X = 160;
  function isDebugOverlayEnabled() {
    return DEBUG_OVERLAY_ENABLED.getBooleanValue();
  }
  function drawScrollDebugOverlay(engine, frame2) {
    const transform = engine.window.getComputedStyle(frame2.lyricsElement).transform;
    const viewTop = frame2.scrollTop - new engine.window.DOMMatrix(transform).f;
    const ctx = engine.host.debug?.beginFrame(viewTop);
    if (!ctx)
      return;
    const guide = (color, label, y2) => {
      ctx.strokeStyle = color;
      ctx.fillStyle = color;
      ctx.fillText(label, 0, y2);
      ctx.beginPath();
      ctx.moveTo(GUIDE_START_X, y2);
      ctx.lineTo(GUIDE_END_X, y2);
      ctx.stroke();
    };
    guide("green", "visible top", frame2.scrollTop);
    guide("blue", "visible bottom", frame2.scrollTop + frame2.viewportHeight);
    guide("yellow", "target", frame2.scrollTop + frame2.targetOffset);
    const last = engine.lastScrollDebugContext;
    drawLineColumn(ctx, viewTop, 0, "realtime", frame2.followedLines, frame2.lineCenters, frame2.scrollTimeS, frame2);
    drawLineColumn(ctx, viewTop, LAST_SCROLL_COLUMN_X, "last scroll", last.activeElms, last.centers, last.lyricScrollTime, frame2);
  }
  function drawLineColumn(ctx, viewTop, x, title, lines, centers, scrollTimeS, { endingThresholdS }) {
    ctx.strokeStyle = "red";
    ctx.fillStyle = "red";
    ctx.fillText(title, x + 2, viewTop + 45);
    ctx.fillText(`scroll time: ${scrollTimeS.toFixed(3)}`, x + 2, viewTop + 60);
    for (const line of lines) {
      const untilStartS = line.time - scrollTimeS;
      const endS = line.time + line.duration;
      const untilEndS = endS - scrollTimeS;
      const color = untilEndS < endingThresholdS ? "gray" : untilStartS > 0 ? "magenta" : "orange";
      ctx.strokeStyle = color;
      ctx.fillStyle = color;
      ctx.beginPath();
      ctx.moveTo(x + 5, line.position);
      ctx.lineTo(x + 5, line.position + line.height);
      ctx.stroke();
      ctx.fillText(`time: start=${line.time.toFixed(2)} end=${endS.toFixed(2)}`, x + 15, line.position);
      ctx.fillText(`till active: ${untilStartS.toFixed(2)}`, x + 15, line.position + 15);
      ctx.fillText(`till end: ${untilEndS.toFixed(2)}`, x + 15, line.position + 30);
    }
    ctx.strokeStyle = "pink";
    ctx.fillStyle = "pink";
    for (const center of centers) {
      ctx.beginPath();
      ctx.arc(x + 5, center, 5, 0, 2 * Math.PI, false);
      ctx.fill();
    }
  }

  // node_modules/@braccato/core/dist/engine/autoScroll.js
  var LYRIC_ENDING_THRESHOLD_S = registerThemeSetting("blyrics-lyric-ending-threshold-s", 0.5);
  var SCROLL_DEADBAND_PX = 2;
  function followFocusedLines(tick) {
    const { engine, lyricsElement, now } = tick;
    if (isAutoScrolling(engine, now))
      scrollToFocusedLines(tick);
    if (engine.wasUserScrolling && engine.scrollResumeTime < now) {
      engine.host.setResumeAffordanceVisible(false);
      lyricsElement.classList.remove(USER_SCROLLING_CLASS);
      engine.wasUserScrolling = false;
    }
    decaySkipScrolls(engine, now, !tick.countEveryUserScroll);
  }
  function isAutoScrolling(engine, now) {
    return engine.scrollResumeTime < now || engine.scrollPos === -1;
  }
  function lastSungLine(engine) {
    return engine.lines.findLast((line) => line.lyricElement.dataset.instrumental !== "true");
  }
  function scrollToFocusedLines(tick) {
    const { engine, lyricsElement, scroller, scrollTimeS, config, smoothScroll, jumped } = tick;
    const followedLines = tick.focusedLines.length > 0 ? tick.focusedLines : engine.lines.slice(0, 1);
    const leadLine = followedLines.at(-1);
    if (!leadLine)
      return;
    const targetOffset = scroller.height * getTargetScrollRatio(engine, lyricsElement);
    const endingThresholdS = LYRIC_ENDING_THRESHOLD_S.getNumberValue();
    const sungLines = followedLines.filter((line) => line === leadLine || scrollTimeS < line.time + line.duration - endingThresholdS);
    const lineCenters = sungLines.map((line) => line.position + line.height / 2);
    const anchor = findScrollAnchor(sungLines, scrollTimeS);
    const target = computeActiveLinesScrollTop(sungLines, anchor, scroller.height, engine.cachedScrollInsets, targetOffset);
    const toScrollTop = clamp(creditsAwareScrollTop(engine, target.scrollTop, targetOffset), 0, scroller.maxScrollTop);
    if (isDebugOverlayEnabled()) {
      drawScrollDebugOverlay(engine, {
        lyricsElement,
        scrollTop: scroller.scrollTop,
        viewportHeight: scroller.height,
        targetOffset,
        followedLines,
        lineCenters,
        scrollTimeS,
        endingThresholdS
      });
    }
    const pinned = engine.pinnedScrollLine;
    const pinnedLineFinished = pinned !== null && pinned !== anchor && (!sungLines.includes(pinned) || scrollTimeS >= pinned.time + pinned.duration);
    const mustCommit = tick.focusChanged || pinnedLineFinished || engine.wasUserScrolling;
    const fromScrollTop = scroller.scrollTop;
    const moves = Math.abs(toScrollTop - fromScrollTop) > SCROLL_DEADBAND_PX;
    const animatesScroll = smoothScroll && config.enabled.scroll;
    const request = () => ({
      lines: getLineScrollItems(engine, engine.lines),
      activeLine: leadLine,
      fromScrollTop,
      toScrollTop,
      viewportHeight: scroller.height,
      config,
      continuesEngineScroll: !jumped && !engine.wasUserScrolling && engine.scrollPos >= 0 && Math.abs(fromScrollTop - engine.scrollPos) <= SCROLL_DEADBAND_PX
    });
    const msUntilLeadLine = (leadLine.time - scrollTimeS) * 1e3;
    const leadLineIsNext = msUntilLeadLine > 0 && msUntilLeadLine <= SCROLL_PREPARE_LEAD_MS;
    if (animatesScroll && moves && !mustCommit && leadLineIsNext && !engine.lastScrollElements.includes(leadLine)) {
      updateVisibleLyricWillChange(engine, engine.lines, fromScrollTop, toScrollTop, scroller.height);
      prepareUpcomingLineScroll(engine, request());
    }
    if (!mustCommit)
      return;
    engine.lastScrollElements = followedLines;
    engine.pinnedScrollLine = target.overflowsBand ? anchor : null;
    engine.lastScrollDebugContext = { lyricScrollTime: scrollTimeS, centers: lineCenters, activeElms: followedLines };
    if (smoothScroll && moves) {
      if (config.enabled.scroll) {
        updateVisibleLyricWillChange(engine, engine.lines, fromScrollTop, toScrollTop, scroller.height);
        commitOrPrepareLineScroll(engine, request());
      }
    } else {
      dropPendingLineScroll(engine);
    }
    writeEngineScrollTop(engine, scroller.element, toScrollTop, tick.now);
  }
  function creditsAwareScrollTop(engine, scrollTop, targetOffset) {
    const credits = engine.cachedCreditsItem;
    const lastLine = lastSungLine(engine);
    if (!engine.creditsFocused || !credits || !lastLine)
      return scrollTop;
    const creditsCentered = credits.position + credits.height / 2 - targetOffset;
    const lastLineAtTop = lastLine.position - engine.cachedScrollInsets.top;
    return Math.min(creditsCentered, lastLineAtTop);
  }

  // node_modules/@braccato/core/dist/engine/timingLogs.js
  var TIMING_LOGS_ENABLED = registerThemeSetting("blyrics-debug-animation-timing", false);
  var VISIBILITY_LOG_WINDOW_MS = 3e3;
  var PER_LINE_LOG_INTERVAL_MS = 750;
  var LOGGED_OFFSET_THRESHOLD_MS = 30;
  var lastLogTimes = /* @__PURE__ */ new WeakMap();
  function shouldLogAnimationTiming(engine, line, sample, now) {
    if (!TIMING_LOGS_ENABLED.getBooleanValue())
      return false;
    const inVisibilityWindow = now < engine.animationTimingVisibilityLogUntil;
    if (!inVisibilityWindow && Math.abs(sample.offsetMs) < LOGGED_OFFSET_THRESHOLD_MS)
      return false;
    if (now - (lastLogTimes.get(line) ?? 0) < PER_LINE_LOG_INTERVAL_MS)
      return false;
    lastLogTimes.set(line, now);
    return true;
  }
  function logAnimationTiming(engine, reason, line, lineIndex, sample, lyricTimeS, accumulatedOffsetMs, learnedOffsetMs = engine.learnedAnimationTimingOffsetMs) {
    if (!TIMING_LOGS_ENABLED.getBooleanValue())
      return;
    engine.host.log("WAAPI timing", {
      reason,
      lineIndex,
      lineTimeS: roundedSeconds(line.time),
      mediaTimeS: roundedSeconds(lyricTimeS),
      actualTimeMs: roundedMs(sample.actualTimeMs),
      expectedTimeMs: roundedMs(sample.expectedTimeMs),
      offsetMs: roundedMs(sample.offsetMs),
      learnedOffsetMs: roundedMs(learnedOffsetMs),
      appliedTimingOffsetMs: roundedMs(sample.appliedTimingOffsetMs),
      biasOffsetMs: roundedMs(sample.biasOffsetMs),
      residualOffsetMs: roundedMs(sample.offsetMs),
      accumulatedOffsetMs: roundedMs(accumulatedOffsetMs),
      playState: sample.playState,
      text: linePreview(line)
    });
  }
  function logAnimationCleanup(engine, reason, line, lineIndex, lyricTimeS, staleAfterS) {
    if (!TIMING_LOGS_ENABLED.getBooleanValue())
      return;
    engine.host.log("Animation cleanup", {
      reason,
      lineIndex,
      lineTimeS: roundedSeconds(line.time),
      mediaTimeS: roundedSeconds(lyricTimeS),
      staleAnimationEndTimeS: roundedSeconds(staleAfterS),
      runningAnimationCount: countAnimations(line),
      text: linePreview(line)
    });
  }
  function noteVisibilityChange(engine) {
    if (!TIMING_LOGS_ENABLED.getBooleanValue() || !engine.lyricsContainer)
      return;
    const visibilityState = engine.document.visibilityState;
    const runningAnimationCount = engine.lines.reduce((count, line) => count + countAnimations(line), 0);
    if (visibilityState !== "visible") {
      engine.host.log("Visibility changed; WAAPI animations left intact", {
        visibilityState,
        runningAnimationCount,
        resetSkipped: true
      });
      return;
    }
    engine.animationTimingVisibilityLogUntil = Date.now() + VISIBILITY_LOG_WINDOW_MS;
    engine.host.log("Visibility changed; keeping WAAPI animations for timing verification", {
      visibilityState,
      runningAnimationCount,
      resetSkipped: true,
      timingLogWindowMs: VISIBILITY_LOG_WINDOW_MS
    });
  }
  function countAnimations(line) {
    return line.parts.reduce((count, part) => count + part.animations.length, line.animations.length);
  }
  function roundedSeconds(timeS) {
    return roundedMs(timeS * 1e3) / 1e3;
  }
  function linePreview(line) {
    return line.lyricElement.textContent?.trim().replace(/\s+/g, " ").slice(0, 80) ?? "";
  }

  // node_modules/@braccato/core/dist/engine/animationDrift.js
  var LEARN_RATE = 0.08;
  var LEARN_SAMPLE_LIMIT_MS = 80;
  var MAX_LEARNED_OFFSET_MS = 80;
  var ACCUMULATION_DECAY = 1.08;
  var ACCUMULATION_WEIGHT = 0.4;
  var RESET_THRESHOLD_MS = 100;
  function correctLineDrift({ engine, line, lineIndex, lyricTimeS, isPlaying, now }) {
    const sample = largestDriftSample(line, lyricTimeS);
    line.accumulatedOffsetMs /= ACCUMULATION_DECAY;
    if (sample === null)
      return;
    if (!isUsableForDrift(sample, isPlaying)) {
      if (shouldLogAnimationTiming(engine, line, sample, now)) {
        logAnimationTiming(engine, "ignored-sample", line, lineIndex, sample, lyricTimeS, line.accumulatedOffsetMs);
      }
      return;
    }
    const learnedOffsetMs = learnTimingOffset(engine, sample);
    line.accumulatedOffsetMs += sample.offsetMs * ACCUMULATION_WEIGHT;
    if (shouldLogAnimationTiming(engine, line, sample, now)) {
      const accumulatedMs = line.accumulatedOffsetMs;
      logAnimationTiming(engine, "sample", line, lineIndex, sample, lyricTimeS, accumulatedMs, learnedOffsetMs);
    }
    const drifted = Math.abs(line.accumulatedOffsetMs) > RESET_THRESHOLD_MS;
    if (line.isAnimating && isPlaying && drifted) {
      logAnimationTiming(engine, "drift-reset", line, lineIndex, sample, lyricTimeS, line.accumulatedOffsetMs);
      resetLineAnimationState(line);
    }
  }
  function isUsableForDrift(sample, isPlaying) {
    return isPlaying && (sample.playState === "running" || sample.playState === "finished");
  }
  function learnTimingOffset(engine, sample) {
    if (Math.abs(sample.biasOffsetMs) > LEARN_SAMPLE_LIMIT_MS)
      return engine.learnedAnimationTimingOffsetMs;
    const learned = engine.learnedAnimationTimingOffsetMs;
    engine.learnedAnimationTimingOffsetMs = clamp(learned + (sample.biasOffsetMs - learned) * LEARN_RATE, -MAX_LEARNED_OFFSET_MS, MAX_LEARNED_OFFSET_MS);
    return engine.learnedAnimationTimingOffsetMs;
  }

  // node_modules/@braccato/core/dist/engine/wordAnimations.js
  var SWIPE_LEAD_RATIO = registerThemeSetting("blyrics-swipe-lead-ratio", 0.1);
  var SWIPE_DURATION_RATIO = registerThemeSetting("blyrics-swipe-duration-ratio", 1.6);
  var LINE_SYNCED_WORD_CLASS2 = "blyrics-line-synced-word";
  var INSTANT_MS2 = 1;
  var SHOWN = [{ opacity: 1 }, { opacity: 1 }];
  var FADE_IN = [{ opacity: 0 }, { opacity: 1 }];
  function startWordAnimations(engine, part, config, lyricTimeS, appliedTimingOffsetMs) {
    resetPartAnimations(part);
    const word = wordTimeline(engine, part, config, lyricTimeS, appliedTimingOffsetMs);
    const highlight = part.lyricElement.classList.contains(LINE_SYNCED_WORD_CLASS2) ? lineSyncedHighlight(word) : richSyncedHighlight(word);
    const motion = config.enabled.wordWobble ? [...wobble(word), ...letterWave2(word)] : [];
    part.animations = [...highlight, ...mirrorHighlightAnimations(part, highlight), ...motion];
  }
  function startWordExitAnimation(part, config) {
    resetPartAnimations(part);
    const fades = config.enabled.highlightFade;
    const durationMs = fades ? config.highlight.fadeOutDurationMs : INSTANT_MS2;
    const glowRest = glowShows(part, config) ? { filter: config.highlight.glowTo } : {};
    const fadeOut = part.highlightElement.animate([
      { opacity: 1, ...glowRest },
      { opacity: 0, ...glowRest }
    ], {
      duration: durationMs,
      easing: fades ? config.highlight.fadeOutEasing : "linear",
      fill: "none"
    });
    part.animations = [fadeOut, ...mirrorHighlightAnimations(part, [fadeOut])];
    fadeOut.addEventListener("finish", () => resetPartAnimations(part), { once: true });
  }
  function wordTimeline(engine, part, config, lyricTimeS, appliedTimingOffsetMs) {
    const durationMs = Math.max(0, part.duration * 1e3);
    return {
      engine,
      part,
      config,
      appliedTimingOffsetMs,
      elapsedMs: (lyricTimeS - part.time) * 1e3,
      durationMs,
      swipeLeadMs: durationMs * SWIPE_LEAD_RATIO.getNumberValue(),
      swipeDurationMs: durationMs * SWIPE_DURATION_RATIO.getNumberValue(),
      glowDurationMs: Math.max(durationMs * config.highlight.glowDurationRatio, config.highlight.glowMinDurationMs)
    };
  }
  function scheduledTimeMs(word, elapsedMs, durationMs) {
    return correctedAnimationTimeMs(elapsedMs, word.appliedTimingOffsetMs, durationMs);
  }
  function followSong(word, animation, currentTimeMs, { offsetMs = 0, skipDriftSample = false } = {}) {
    const { appliedTimingOffsetMs } = word;
    followSongClock(word.engine, animation, { appliedTimingOffsetMs, offsetMs, skipDriftSample });
    seekAnimation(word.engine, animation, currentTimeMs);
    return animation;
  }
  function glowShows(part, config) {
    return config.enabled.highlightGlow && !part.glowSuppressed;
  }
  function richSyncedHighlight(word) {
    const { part, config } = word;
    const animations = config.enabled.highlightSwipe ? swipe(word) : [];
    const show = part.highlightElement.animate(SHOWN, { duration: INSTANT_MS2, easing: "linear", fill: "forwards" });
    animations.push(followSong(word, show, scheduledTimeMs(word, word.elapsedMs, INSTANT_MS2)));
    if (glowShows(part, config))
      animations.push(glow(word, word.glowDurationMs));
    return animations;
  }
  function lineSyncedHighlight(word) {
    const { part, config } = word;
    const fades = config.enabled.highlightFade;
    const durationMs = fades ? config.highlight.fadeInDurationMs : INSTANT_MS2;
    const fadeIn = part.highlightElement.animate(FADE_IN, {
      duration: durationMs,
      easing: fades ? config.highlight.fadeInEasing : "linear",
      fill: "forwards"
    });
    const animations = [followSong(word, fadeIn, scheduledTimeMs(word, word.elapsedMs, durationMs))];
    if (glowShows(part, config))
      animations.push(glow(word, config.highlight.glowMinDurationMs));
    return animations;
  }
  function swipe(word) {
    const { part, swipeLeadMs, swipeDurationMs } = word;
    const currentTimeMs = scheduledTimeMs(word, word.elapsedMs + swipeLeadMs, swipeDurationMs);
    return part.sweep ? compositedSwipe(word, part.sweep, currentTimeMs) : [];
  }
  function compositedSwipe(word, cells, currentTimeMs) {
    const { part, config, swipeLeadMs, swipeDurationMs } = word;
    const rtl = part.highlightElement.classList.contains(RTL_CLASS);
    const timing = {
      duration: swipeDurationMs,
      easing: config.highlight.swipeEasing,
      fill: "both"
    };
    const animations = [];
    cells.forEach((cell, index) => {
      const span = cell.span ?? { start: index / cells.length, width: 1 / cells.length };
      const plan = planCellSweep(swipeRamp(config), span, rtl);
      if (!plan)
        return;
      for (const [element, keyframes] of [
        [cell.mask, plan.mask],
        [cell.text, plan.text]
      ]) {
        const slide = element.animate(keyframes, timing);
        animations.push(followSong(word, slide, currentTimeMs, { offsetMs: swipeLeadMs, skipDriftSample: animations.length > 0 }));
      }
    });
    return animations;
  }
  function glow(word, durationMs) {
    const { part, config } = word;
    const keyframes = [{ filter: config.highlight.glowFrom }, { filter: config.highlight.glowTo }];
    const shrink = part.highlightElement.animate(keyframes, {
      duration: durationMs,
      easing: config.highlight.glowEasing,
      fill: config.highlight.glowRestingInvisible ? "none" : "forwards"
    });
    return followSong(word, shrink, scheduledTimeMs(word, word.elapsedMs, durationMs), { skipDriftSample: true });
  }
  function wobble(word) {
    const { wobbleFrom, wobblePeak, wobblePeakOffset, wobblePeakEasing, wobbleSettle, wobbleSettleOffset } = word.config.word;
    const { wobbleTo, wobbleEndEasing, wobbleDurationMs, wobbleEasing } = word.config.word;
    const keyframes = [
      { transform: wobbleFrom },
      { transform: wobblePeak, offset: wobblePeakOffset, easing: wobblePeakEasing },
      { transform: wobbleSettle, offset: Math.max(wobblePeakOffset, wobbleSettleOffset) },
      { transform: wobbleTo, easing: wobbleEndEasing }
    ];
    const timing = { duration: wobbleDurationMs, easing: wobbleEasing, fill: "forwards" };
    const currentTimeMs = scheduledTimeMs(word, word.elapsedMs, wobbleDurationMs);
    return word.part.wobbleElements.map((element) => followSong(word, element.animate(keyframes, timing), currentTimeMs));
  }
  function letterWave2(word) {
    const { part } = word;
    const letterCount = part.letterElements?.length ?? 0;
    if (letterCount === 0)
      return [];
    const run = planLetterWaveRun(word, letterCount);
    const animations = [];
    floatLetters(word, run, part.letterElements, true, animations);
    floatLetters(word, run, part.highlightLetterElements, false, animations);
    return animations;
  }
  function planLetterWaveRun(word, letterCount) {
    const { config } = word;
    const emphasise = word.part.lyricElement.dataset.longWord === "true";
    const emphasisPeak = emphasise ? ` scale(${config.letterWave.emphasisScale})` : "";
    const emphasisRest = emphasise ? " scale(1)" : "";
    const keyframes = [
      { transform: `translateY(0)${emphasisRest}`, easing: config.letterWave.riseEasing },
      {
        transform: `${config.letterWave.transform}${emphasisPeak}`,
        offset: LETTER_WAVE_CREST_OFFSET,
        easing: config.letterWave.fallEasing
      },
      { transform: `${config.letterWave.settle}${emphasisRest}` }
    ];
    const waves = planLetterWave(swipeRamp(config), letterCount, word.durationMs, word.swipeDurationMs, word.swipeLeadMs, config.letterWave.durationMs);
    const headStartMs = Math.max(0, -Math.min(...waves.map((wave) => wave.delayMs)));
    const waveEndsMs = waves.map((wave) => wave.delayMs + wave.durationMs);
    const lastWaveEndMs = Math.max(...waveEndsMs);
    return {
      waves,
      keyframes,
      signature: JSON.stringify(keyframes),
      headStartMs,
      lastEndingWaveIndex: waveEndsMs.lastIndexOf(lastWaveEndMs),
      startAtMs: scheduledTimeMs(word, word.elapsedMs + headStartMs, headStartMs + lastWaveEndMs)
    };
  }
  function floatLetters(word, run, letters, isBaseText, animations) {
    letters?.forEach((letterElement, index) => {
      const wave = run.waves[index];
      const delayMs = wave.delayMs + run.headStartMs;
      const float = acquireWaveAnimation(word.engine, letterElement, run.keyframes, run.signature, {
        duration: wave.durationMs,
        delay: delayMs,
        fill: "forwards"
      });
      const skipDriftSample = !isBaseText || index !== run.lastEndingWaveIndex;
      animations.push(followSong(word, float, run.startAtMs, { offsetMs: run.headStartMs, skipDriftSample }));
      if (!GECKO_REDRAW || !isBaseText)
        return;
      const redraw = letterElement.animate(GECKO_REDRAW_KEYFRAMES, {
        duration: GECKO_REDRAW_PERIOD_MS,
        iterations: wave.durationMs / GECKO_REDRAW_PERIOD_MS,
        delay: delayMs,
        composite: "add"
      });
      animations.push(followSong(word, redraw, run.startAtMs, { offsetMs: run.headStartMs, skipDriftSample: true }));
    });
  }

  // node_modules/@braccato/core/dist/engine/lineAnimations.js
  function startLineAnimations(engine, line, config, lyricTimeS) {
    const appliedTimingOffsetMs = engine.learnedAnimationTimingOffsetMs;
    if (!isInstrumental(line))
      placeContextSweeps(line, config);
    startLineEntrance(engine, line, config, lyricTimeS, appliedTimingOffsetMs);
    if (isInstrumental(line)) {
      startInstrumentalAnimations(engine, line, config, lyricTimeS, appliedTimingOffsetMs);
      return;
    }
    suppressInvisibleWordGlows(engine, line, config);
    for (const part of line.parts)
      startWordAnimations(engine, part, config, lyricTimeS, appliedTimingOffsetMs);
  }
  function startLineExitAnimations(line, config, lyricTimeS) {
    startLineExit(line, config);
    if (isInstrumental(line)) {
      startInstrumentalExitAnimations(line, config, lyricTimeS);
      return;
    }
    for (const part of line.parts) {
      if (lyricTimeS >= part.time)
        startWordExitAnimation(part, config);
      else
        resetPartAnimations(part);
    }
  }
  function isInstrumental(line) {
    return line.lyricElement.dataset.instrumental === "true";
  }
  function startLineEntrance(engine, line, config, lyricTimeS, appliedTimingOffsetMs) {
    resetPartAnimations(line);
    if (!config.enabled.lineScale)
      return;
    const { enterFrom, enterTo, enterEasing, durationMs } = config.line;
    const entrance = line.lyricElement.animate([{ transform: enterFrom }, { transform: enterTo }], {
      duration: durationMs,
      easing: enterEasing,
      fill: "forwards"
    });
    followSongClock(engine, entrance, { appliedTimingOffsetMs, offsetMs: 0 });
    const elapsedMs = (lyricTimeS - line.time) * 1e3;
    seekAnimation(engine, entrance, correctedAnimationTimeMs(elapsedMs, appliedTimingOffsetMs, durationMs));
    line.animations = [entrance];
  }
  function startLineExit(line, config) {
    resetPartAnimations(line);
    if (!config.enabled.lineScale)
      return;
    const { exitFrom, exitTo, exitEasing, durationMs } = config.line;
    const exit = line.lyricElement.animate([{ transform: exitFrom }, { transform: exitTo }], {
      duration: durationMs,
      easing: exitEasing,
      fill: "none"
    });
    line.animations = [exit];
    exit.addEventListener("finish", () => resetPartAnimations(line), { once: true });
  }

  // node_modules/@braccato/core/dist/engine/lineLifecycle.js
  var ANIMATION_PREPARE_AHEAD_S = 2;
  var LINE_END_GRACE_S = 0.05;
  var STALE_ANIMATION_GRACE_S = 0.05;
  function driveLineAnimations(tick) {
    const { engine, lyricTimeS, playhead } = tick;
    const lines = engine.lines;
    const prepareAheadS = playhead.isPlaying ? ANIMATION_PREPARE_AHEAD_S : 0;
    const linesToStart = [];
    for (let index = 0; index < lines.length; index++) {
      const line = lines[index];
      const nextLineStartS = lines[index + 1]?.time ?? Infinity;
      const animationEndS = Math.max(nextLineStartS, line.time + line.duration + LINE_END_GRACE_S);
      if (lyricTimeS + prepareAheadS >= line.time && lyricTimeS < animationEndS) {
        updateLineAnimationState(tick, line, index);
        if (!line.isAnimating)
          linesToStart.push(line);
      } else {
        retireLine(tick, line, index, animationEndS);
      }
    }
    for (const line of linesToStart)
      startLine(tick, line);
  }
  function updateLineAnimationState(tick, line, index) {
    const { lyricTimeS, playhead } = tick;
    if (!line.isSelected) {
      line.isSelected = true;
      line.lyricElement.classList.add(ANIMATING_CLASS);
    }
    if (line.isAnimationPlayStatePlaying !== playhead.isPlaying) {
      line.isAnimationPlayStatePlaying = playhead.isPlaying;
      setAnimationsPlayState(line, playhead.isPlaying);
      if (playhead.isPlaying)
        line.isAnimating = false;
    }
    const playbackDiscontinuity = playhead.jumped && playhead.isPlaying || playhead.mediaClockRanBackwards || playhead.seekedWhilePaused;
    if (playbackDiscontinuity && line.isAnimating)
      resetLineAnimationState(line);
    updateWordStates(line, lyricTimeS);
    correctLineDrift({
      engine: tick.engine,
      line,
      lineIndex: index,
      lyricTimeS,
      isPlaying: playhead.isPlaying,
      now: tick.now
    });
  }
  function retireLine({ engine, lyricTimeS, playhead, config }, line, index, animationEndS) {
    const staleAfterS = animationEndS + config.highlight.fadeOutDurationMs / 1e3 + STALE_ANIMATION_GRACE_S;
    const isStale = lyricTimeS > staleAfterS;
    const wasSelected = line.isSelected;
    if (wasSelected) {
      if (playhead.isPlaying || playhead.jumped || playhead.seekedWhilePaused) {
        if (isStale) {
          logAnimationCleanup(engine, "selected-stale-reset", line, index, lyricTimeS, staleAfterS);
          resetLineAnimationState(line);
        } else {
          startLineExitAnimations(line, config, lyricTimeS);
          markLineAnimationsStopped(line);
        }
      } else {
        setAnimationsPlayState(line, false);
        line.isAnimationPlayStatePlaying = false;
      }
      line.isSelected = false;
      clearLineStateClasses(line);
    } else if (hasLineAnimations(line) && (playhead.jumped || isStale)) {
      logAnimationCleanup(engine, playhead.jumped ? "time-jump-reset" : "stale-reset", line, index, lyricTimeS, staleAfterS);
      resetLineAnimationState(line);
    }
    if (wasSelected || playhead.jumped)
      updateWordStates(line, lyricTimeS);
  }
  function startLine({ engine, lyricTimeS, playhead, config, now }, line) {
    startLineAnimations(engine, line, config, lyricTimeS);
    line.isAnimating = true;
    line.lastAnimSetupAt = now;
    line.isAnimationPlayStatePlaying = playhead.isPlaying;
    line.accumulatedOffsetMs = 0;
    if (!playhead.isPlaying)
      setAnimationsPlayState(line, false);
  }

  // node_modules/@braccato/core/dist/engine/tick.js
  var NO_LYRICS_ELEMENT_LOG = "No lyrics element found on the page, skipping lyrics injection";
  var TICK_ERROR_LOG = "Error in lyrics tick:";
  function resolveTickOptions(options) {
    return {
      isPlaying: options.isPlaying,
      eventCreationTime: options.eventCreationTime ?? NO_PLAYER_SNAPSHOT,
      smoothScroll: options.smoothScroll ?? true,
      globalLyricOffset: options.globalLyricOffset ?? 0,
      lyricOffset: options.lyricOffset ?? 0,
      richsyncOffsetTrim: options.richsyncOffsetTrim ?? 0,
      lineOffsetTrim: options.lineOffsetTrim ?? 0,
      passiveScrollEnabled: options.passiveScrollEnabled ?? false,
      playbackRate: usablePlaybackRate(options.playbackRate),
      followPausedSeeks: options.followPausedSeeks ?? false,
      countEveryUserScroll: options.countEveryUserScroll ?? false
    };
  }
  function usablePlaybackRate(rate) {
    return rate !== void 0 && Number.isFinite(rate) && rate > 0 ? rate : 1;
  }
  function tickView(engine, reportedTimeS, options) {
    rememberTickOptions(engine, options);
    if (reportedTimeS === 0 && !options.isPlaying)
      return "ok";
    if (hasNoLyricsPlaceholder(engine)) {
      stopPassiveScrollLoop(engine);
      return "ok";
    }
    if (hasUnsyncedLyrics(engine)) {
      followUnsyncedLyrics(engine, options);
      return "ok";
    }
    const now = Date.now();
    const playhead = advancePlaybackClock(reportedTimeS, options, engine.playbackRate, now);
    if (playhead.jumped)
      dropPendingLineScroll(engine);
    if (!engine.host.isViewVisible()) {
      clearVisibleLyricWillChange(engine);
      return "ok";
    }
    if (engine.host.syncAdState())
      return "ok";
    const lyricsElement = engine.lyricsContainer;
    if (!lyricsElement) {
      engine.host.log(NO_LYRICS_ELEMENT_LOG);
      return "lyrics-missing";
    }
    try {
      renderSyncedLyrics(engine, lyricsElement, playhead, options, now);
    } catch (error) {
      if (!isUndefinedAccessError(error))
        engine.host.log(TICK_ERROR_LOG, error);
    }
    return "ok";
  }
  function rememberTickOptions(engine, options) {
    engine.lastTickOptions = options;
    engine.passiveScrollEnabled = options.passiveScrollEnabled;
    if (engine.playbackRate === options.playbackRate)
      return;
    engine.playbackRate = options.playbackRate;
    applyPlaybackRateToRunningAnimations(engine);
  }
  function followUnsyncedLyrics(engine, { isPlaying, passiveScrollEnabled }) {
    if (engine.layout === "stage")
      return;
    if (isPlaying && !playbackClock.lastPlayState)
      engine.scrollResumeTime = 0;
    playbackClock.lastPlayState = isPlaying;
    if (passiveScrollEnabled)
      startPassiveScrollLoop(engine);
  }
  function isUndefinedAccessError(error) {
    return error.message?.includes("undefined") ?? false;
  }
  function renderSyncedLyrics(engine, lyricsElement, playhead, options, now) {
    const lyricTimeS = playhead.timeS + lyricClockShiftS(engine, lyricsElement, options);
    const scrollTimeS = correctedScrollTimeS(engine, lyricTimeS) + getCSSDurationInMs(engine, lyricsElement, "--blyrics-scroll-timing-offset") / 1e3;
    const { config, scrollTiming } = getAnimationSettings(engine, lyricsElement);
    const isStage = engine.layout === "stage";
    const scroller = isStage ? null : readScrollerBeforeWrites(engine);
    if (!isStage && !scroller) {
      clearVisibleLyricWillChange(engine);
      return;
    }
    if (scroller && config.enabled.scroll) {
      const pendingScrollTop = engine.pendingLineScroll?.toScrollTop ?? scroller.scrollTop;
      updateVisibleLyricWillChange(engine, engine.lines, scroller.scrollTop, pendingScrollTop, scroller.height);
    } else {
      stopLineScrolling(engine);
    }
    const focus = focusLines(engine, scrollTimeS, scrollTiming.earlyScrollConsiderS);
    driveLineAnimations({ engine, lyricTimeS, playhead, config, now });
    const creditsFocusChanged = updateCreditsFocus(engine, lyricsElement, scrollTimeS);
    if (!scroller) {
      applyStage(engine, lyricTimeS, playhead.jumped);
      return;
    }
    followFocusedLines({
      engine,
      lyricsElement,
      scroller,
      focusedLines: focus.lines,
      scrollTimeS,
      config,
      smoothScroll: options.smoothScroll,
      countEveryUserScroll: options.countEveryUserScroll,
      jumped: playhead.jumped,
      focusChanged: playhead.jumped || focus.reachedUncommittedLine || creditsFocusChanged,
      now
    });
  }
  function readScrollerBeforeWrites(engine) {
    const element = engine.host.getScrollElement();
    if (!element)
      return null;
    if (element !== engine.observedTabRenderer)
      setupTabRendererObserver(engine, element);
    return {
      element,
      height: engine.cachedTabRendererHeight ?? element.getBoundingClientRect().height,
      scrollTop: element.scrollTop,
      maxScrollTop: Math.max(0, element.scrollHeight - element.clientHeight)
    };
  }
  function stopLineScrolling(engine) {
    dropPendingLineScroll(engine);
    clearVisibleLyricWillChange(engine);
    clearLineScrolls(engine);
  }
  function focusLines(engine, scrollTimeS, earlyScrollConsiderS) {
    const lines = engine.lines;
    const focused = [];
    let reachedUncommittedLine = false;
    for (let index = 0; index < lines.length; index++) {
      const line = lines[index];
      const nextLineStartS = lines[index + 1]?.time ?? Infinity;
      const inFocus = scrollTimeS >= line.time - earlyScrollConsiderS && (scrollTimeS < nextLineStartS || scrollTimeS < line.time + line.duration);
      setLineCurrent(line, inFocus);
      if (!inFocus)
        continue;
      focused.push(line);
      engine.selectedElementIndex = index;
      if (scrollTimeS >= line.time && !engine.lastScrollElements.includes(line))
        reachedUncommittedLine = true;
    }
    return { lines: focused, reachedUncommittedLine };
  }
  function setLineCurrent(line, current) {
    if (line.isScrolled === current)
      return;
    line.isScrolled = current;
    line.lyricElement.classList.toggle(CURRENT_LYRICS_CLASS, current);
  }
  function updateCreditsFocus(engine, lyricsElement, scrollTimeS) {
    const lastLine = lastSungLine(engine);
    const focused = lastLine !== void 0 && (engine.cachedCreditsItem?.height ?? 0) > 0 && scrollTimeS >= lastLine.time + lastLine.duration;
    if (focused === engine.creditsFocused)
      return false;
    engine.creditsFocused = focused;
    if (focused)
      lyricsElement.dataset.creditsFocused = "true";
    else
      delete lyricsElement.dataset.creditsFocused;
    return true;
  }
  function relayout(engine, linesAreRendered) {
    if (engine.layout === "stage") {
      if (!linesAreRendered || !engine.lyricsContainer)
        return false;
      engine.cachedCreditsItem = measureTrailingItem(engine.lyricsContainer, CREDITS_CLASS);
      measureStage(engine);
      return restartContextSweeps(engine);
    }
    applyScrollPadding(engine);
    const scrollElement = engine.host.getScrollElement();
    if (scrollElement)
      measureScrollViewport(engine, scrollElement);
    if (!linesAreRendered)
      return false;
    const lyricsElement = engine.lyricsContainer;
    if (!lyricsElement)
      return false;
    engine.lyricWidth = lyricsElement.clientWidth;
    engine.lyricHeight = lyricsElement.clientHeight;
    measureLinePositions(engine, lyricsElement);
    const restarted = restartContextSweeps(engine);
    engine.cachedCreditsItem = measureTrailingItem(lyricsElement, CREDITS_CLASS);
    engine.cachedFooterItem = measureTrailingItem(lyricsElement, FOOTER_CLASS);
    setupLineCullObserver(engine);
    requestRescroll(engine);
    engine.host.debug?.resize();
    return restarted;
  }
  function restartContextSweeps(engine) {
    let restarted = false;
    for (const line of engine.lines) {
      if (line.isAnimating && line.parts.some((part) => part.sweepContext)) {
        resetLineAnimationState(line);
        restarted = true;
      }
    }
    return restarted;
  }
  function measureLinePositions(engine, lyricsElement) {
    clearOffscreenLineCulling(engine);
    for (const line of engine.lines) {
      const bounds = getRelativeLayoutBounds(lyricsElement, line.lyricElement);
      line.position = bounds.y;
      line.height = bounds.height;
      line.decorations = new Map(lineDecorators(line.lyricElement).map((element) => [element, getRelativeLayoutBounds(lyricsElement, element).y]));
    }
  }
  function cancelLyricPositionUpdate(engine) {
    if (engine.pendingLyricsUpdateFrame === null)
      return;
    engine.window.cancelAnimationFrame(engine.pendingLyricsUpdateFrame);
    engine.pendingLyricsUpdateFrame = null;
  }
  function retickFromPlaybackClock(engine, buildTickOptions) {
    const options = buildTickOptions(playbackClock.lastEventCreationTime, playbackClock.lastPlayState);
    return tickView(engine, playbackClock.lastTime, resolveTickOptions(options));
  }
  function retickAtLastTime(engine) {
    if (engine.lastTickOptions)
      tickView(engine, playbackClock.lastTime, engine.lastTickOptions);
  }
  function scheduleLyricPositionUpdate(engine, isViewRendering, retick) {
    if (engine.pendingLyricsUpdateFrame !== null)
      return;
    dropPendingLineScroll(engine);
    engine.pendingLyricsUpdateFrame = engine.window.requestAnimationFrame(() => {
      engine.pendingLyricsUpdateFrame = null;
      const isRendering = isViewRendering();
      const playSlide = isRendering ? captureDecorationSlide(engine) : null;
      relayout(engine, isRendering);
      playSlide?.();
      if (isRendering)
        retick();
    });
  }

  // node_modules/@braccato/core/dist/engine/instance.js
  function createAnimationEngineInstance(engineDocument, engineWindow, host, layout = "scroll") {
    const reducedMotionQuery = engineWindow.matchMedia(REDUCED_MOTION_QUERY);
    const handleReducedMotionChange = () => clearStyleCaches(engine);
    const engine = {
      document: engineDocument,
      window: engineWindow,
      host,
      lines: [],
      lyricsContainer: null,
      syncType: "none",
      lyricWidth: 0,
      lyricHeight: 0,
      skipScrolls: 0,
      skipScrollsDecayTimes: [],
      scrollResumeTime: 0,
      scrollPos: -1,
      selectedElementIndex: 0,
      wasUserScrolling: false,
      lastScrollElements: [],
      pinnedScrollLine: null,
      lastScrollDebugContext: {
        activeElms: [],
        centers: [],
        lyricScrollTime: 0
      },
      passiveScrollAccumulatedTime: 0,
      passiveLastWallTime: 0,
      passiveScrollTop: null,
      cachedTabRendererHeight: null,
      cachedScrollInsets: NO_SCROLL_INSETS,
      cachedFooterItem: null,
      cachedCreditsItem: null,
      creditsFocused: false,
      cachedLineScrollTiming: /* @__PURE__ */ new Map(),
      tabRendererResizeObserver: null,
      observedTabRenderer: null,
      runningLineScrolls: [],
      elementMotions: /* @__PURE__ */ new Map(),
      easingTables: /* @__PURE__ */ new Map(),
      lineScrollAnimationToken: 0,
      pendingLineScroll: null,
      lineScrollElementTokens: /* @__PURE__ */ new WeakMap(),
      visibleWillChangeElements: /* @__PURE__ */ new Set(),
      culledLineElements: /* @__PURE__ */ new Set(),
      waveAnimationPool: [],
      lineCullObserver: null,
      cachedDurations: /* @__PURE__ */ new Map(),
      cachedCSSValues: /* @__PURE__ */ new Map(),
      cachedAnimationSettings: null,
      passiveScrollEnabled: false,
      lastTickOptions: null,
      playbackRate: 1,
      passiveRAFId: null,
      pendingLyricsUpdateFrame: null,
      learnedAnimationTimingOffsetMs: 0,
      animationTimingVisibilityLogUntil: 0,
      layout,
      stageKey: "",
      stageRemeasured: false,
      stageHeight: 0,
      stageBox: null,
      stageMetrics: /* @__PURE__ */ new Map(),
      stageY: /* @__PURE__ */ new Map(),
      stageMoves: /* @__PURE__ */ new Map(),
      stageFades: /* @__PURE__ */ new Map(),
      stageBlurs: /* @__PURE__ */ new Map(),
      stageFontSize: 16,
      destroy: () => {
        liveEngines.delete(engine);
        reducedMotionQuery.removeEventListener("change", handleReducedMotionChange);
        engine.tabRendererResizeObserver?.disconnect();
        engine.tabRendererResizeObserver = null;
        engine.observedTabRenderer = null;
        engine.lineCullObserver?.disconnect();
        engine.lineCullObserver = null;
        stopPassiveScrollLoop(engine);
        cancelLyricPositionUpdate(engine);
      }
    };
    reducedMotionQuery.addEventListener("change", handleReducedMotionChange);
    liveEngines.add(engine);
    return engine;
  }

  // node_modules/@braccato/core/dist/view.js
  var INITIAL_SKIP_SCROLLS = 2;
  var SKIP_SCROLL_DECAY_MS = 2e3;
  function buildInstrumentalLine(doc, lyricElement, lyrics, lineIndex) {
    createInstrumentalElement(doc, lyricElement, lyrics[lineIndex].durationMs);
    lyricElement.dataset.instrumental = "true";
    const agent = findNearestAgent(lyrics, lineIndex);
    if (agent) {
      lyricElement.dataset.agent = agent;
    }
    if (isNearestLyricRtl(lyrics, lineIndex)) {
      lyricElement.classList.add(RTL_CLASS);
      lyricElement.dataset.direction = "rtl";
    }
  }
  function buildSungLine(doc, lyricElement, lyricItem, line) {
    const parts = lyricItem.parts && lyricItem.parts.length > 0 && !disableRichsync.getBooleanValue() ? lyricItem.parts : buildLineSyncedParts(lyricItem);
    applyDirection(lyricElement, lyricItem.words);
    createLyricsLine(doc, parts, line, lyricElement);
    lyricElement.style.setProperty("--blyrics-duration", lyricItem.durationMs + "ms");
    if (lyricItem.agent) {
      lyricElement.dataset.agent = lyricItem.agent;
    }
  }
  function formatSongwriters(names) {
    return names.length > 1 ? `${names.slice(0, -1).join(", ")} & ${names.at(-1)}` : names[0] ?? "";
  }
  function buildCredits(doc, songwriters) {
    const credits = doc.createElement("p");
    credits.className = CREDITS_CLASS;
    const text = doc.createElement("span");
    text.className = CREDITS_TEXT_CLASS;
    const names = doc.createElement("span");
    names.className = CREDITS_NAMES_CLASS;
    names.dir = "auto";
    names.textContent = formatSongwriters(songwriters);
    text.appendChild(names);
    credits.appendChild(text);
    return credits;
  }
  var lineSignatures = /* @__PURE__ */ new WeakMap();
  var decorationKeys = /* @__PURE__ */ new WeakMap();
  function decorationKey(item) {
    return JSON.stringify([
      item.words,
      item.translation ?? null,
      item.translations ?? null,
      item.romanization ?? null,
      item.timedRomanization ?? null
    ]);
  }
  var builtViews = /* @__PURE__ */ new WeakMap();
  var builtTimings = /* @__PURE__ */ new WeakMap();
  function lineTimings(line, parts = line.parts) {
    return [line.time, line.duration, ...parts.flatMap((part) => [part.time, part.duration])];
  }
  function timingsUnchanged(line) {
    const built = builtTimings.get(line);
    if (built === void 0)
      return false;
    const now = lineTimings(line, line.parts.slice(0, (built.length - 2) / 2));
    return now.length === built.length && now.every((value, index) => value === built[index]);
  }
  function buildContext(engine, lyrics, options) {
    return {
      allZero: lyrics.every((item) => item.startTimeMs === 0),
      languages: resolveLyricLanguages(lyrics, options.language),
      seek: (timeS) => engine.host.seek(playerTimeForLyricTime(engine, timeS))
    };
  }
  function viewKey(context) {
    return `${context.allZero}|${lyricBuildSettingsKey()}`;
  }
  function lineSignature(lyrics, lineIndex) {
    const item = lyrics[lineIndex];
    const parts = item.parts?.map((part) => [
      part.startTimeMs,
      part.durationMs,
      part.words,
      part.isBackground === true,
      part.backgroundGroup ?? null,
      part.explicit === true
    ]);
    const neighbours = item.isInstrumental ? [findNearestAgent(lyrics, lineIndex), isNearestLyricRtl(lyrics, lineIndex)] : null;
    return JSON.stringify([
      item.startTimeMs,
      item.durationMs,
      item.words,
      item.isInstrumental === true,
      item.agent ?? null,
      parts ?? null,
      neighbours,
      decorationKey(item)
    ]);
  }
  function buildLine(doc, lyrics, lineIndex, context) {
    const lyricItem = lyrics[lineIndex];
    const lyricElement = doc.createElement("div");
    const line = newLineData(lyricElement, lyricItem.startTimeMs, lyricItem.durationMs);
    lyricElement.dataset.time = String(line.time);
    lyricElement.dataset.duration = String(line.duration);
    lyricElement.dataset.lineNumber = String(lineIndex);
    lyricElement.classList.add(LINE_CLASS);
    lyricElement.dir = "auto";
    applyLyricLanguage(lyricElement, context.languages[lineIndex]);
    addSeekHandler(context.seek, lyricElement, context.allZero);
    if (lyricItem.isInstrumental) {
      buildInstrumentalLine(doc, lyricElement, lyrics, lineIndex);
    } else {
      buildSungLine(doc, lyricElement, lyricItem, line);
      if (!lyricItem.words?.trim())
        lyricElement.dataset.blank = "true";
    }
    lineSignatures.set(line, lineSignature(lyrics, lineIndex));
    decorationKeys.set(line, decorationKey(lyricItem));
    builtTimings.set(line, lineTimings(line));
    return line;
  }
  function writeContainerState(engine, container, lyrics, options, creditsBefore = null) {
    const doc = engine.document;
    const syncType = deriveSyncType(lyrics);
    container.dataset.sync = syncType;
    if (engine.layout === "stage") {
      container.dataset.layout = "stage";
      const sung = lyrics.filter((item) => !item.isInstrumental && item.words?.trim() && item.agent !== "v1000");
      const onRight = (item) => item.agent === "v2" || item.agent === "v3";
      if (sung.some(onRight) && sung.some((item) => !onRight(item))) {
        container.dataset.stageDuet = "";
      } else {
        delete container.dataset.stageDuet;
      }
    }
    container.dataset.loaderVisible = String(options.loaderVisible);
    if (options.noLyrics) {
      container.dataset.noLyrics = "true";
    } else {
      delete container.dataset.noLyrics;
    }
    container.querySelector(`:scope > .${CREDITS_CLASS}`)?.remove();
    const songwriters = options.songwriters ?? [];
    if (songwriters.length > 0 && !options.noLyrics && !hideCredits.getBooleanValue()) {
      container.insertBefore(buildCredits(doc, songwriters), creditsBefore);
    }
    engine.syncType = syncType;
  }
  function setLyrics(engine, mount, lyrics, options) {
    const doc = engine.document;
    const container = doc.createElement("div");
    container.className = LYRICS_CLASS;
    if (isGecko())
      container.dataset.browserEngine = "gecko";
    else if (isWebKit())
      container.dataset.browserEngine = "webkit";
    mount.replaceChildren(container);
    const context = buildContext(engine, lyrics, options);
    const lines = [];
    for (const lineIndex of lyrics.keys()) {
      const line = buildLine(doc, lyrics, lineIndex, context);
      lines.push(line);
      container.appendChild(line.lyricElement);
    }
    engine.skipScrolls = INITIAL_SKIP_SCROLLS;
    engine.skipScrollsDecayTimes = Array.from({ length: INITIAL_SKIP_SCROLLS }, () => Date.now() + SKIP_SCROLL_DECAY_MS);
    engine.scrollResumeTime = 0;
    writeContainerState(engine, container, lyrics, options);
    engine.lines = lines;
    engine.lyricsContainer = container;
    builtViews.set(engine, { mount, key: viewKey(context), songKey: options.songKey });
    refreshInstrumentalImages(container, engine.window);
    engine.lyricWidth = container.clientWidth;
    engine.lyricHeight = container.clientHeight;
    setupLineCullObserver(engine);
  }
  function matchLines(previous, next) {
    const matches = next.map(() => null);
    let start = 0;
    while (start < previous.length && start < next.length && previous[start] === next[start]) {
      matches[start] = start;
      start++;
    }
    let previousEnd = previous.length;
    let nextEnd = next.length;
    while (previousEnd > start && nextEnd > start && previous[previousEnd - 1] === next[nextEnd - 1]) {
      previousEnd--;
      nextEnd--;
      matches[nextEnd] = previousEnd;
    }
    const rows = previousEnd - start;
    const columns = nextEnd - start;
    if (rows === 0 || columns === 0 || rows * columns > MATCH_SEARCH_LIMIT)
      return matches;
    const lengths = new Uint16Array((rows + 1) * (columns + 1));
    const at2 = (row2, column2) => row2 * (columns + 1) + column2;
    for (let row2 = rows - 1; row2 >= 0; row2--) {
      for (let column2 = columns - 1; column2 >= 0; column2--) {
        lengths[at2(row2, column2)] = previous[start + row2] === next[start + column2] ? lengths[at2(row2 + 1, column2 + 1)] + 1 : Math.max(lengths[at2(row2 + 1, column2)], lengths[at2(row2, column2 + 1)]);
      }
    }
    let row = 0;
    let column = 0;
    while (row < rows && column < columns) {
      if (previous[start + row] === next[start + column]) {
        matches[start + column] = start + row;
        row++;
        column++;
      } else if (lengths[at2(row + 1, column)] >= lengths[at2(row, column + 1)]) {
        row++;
      } else {
        column++;
      }
    }
    return matches;
  }
  var MATCH_SEARCH_LIMIT = 25e4;
  function takeOverlapping(candidates, line) {
    const end = line.time + line.duration;
    const index = candidates.findIndex((old) => {
      const oldEnd = old.time + old.duration;
      return old.time === line.time || old.time < end && line.time < oldEnd;
    });
    return index === -1 ? void 0 : candidates.splice(index, 1)[0];
  }
  function swapLyrics(engine, mount, lyrics, options) {
    const container = engine.lyricsContainer;
    const built = builtViews.get(engine);
    if (container === null || built === void 0 || built.mount !== mount || container.parentElement !== mount) {
      return null;
    }
    if (options.songKey === void 0 || options.songKey !== built.songKey)
      return null;
    const previousLines = engine.lines;
    if (lyrics.length === 0 || previousLines.length === 0)
      return null;
    if (previousLines.some((line) => line.lyricElement.parentNode !== container))
      return null;
    const context = buildContext(engine, lyrics, options);
    if (built.key !== viewKey(context))
      return null;
    const doc = engine.document;
    const previousSignatures = previousLines.map((line) => timingsUnchanged(line) ? lineSignatures.get(line) ?? "" : `\0moved:${lineSignatures.get(line)}`);
    const nextSignatures = lyrics.map((_2, lineIndex) => lineSignature(lyrics, lineIndex));
    const children = Array.from(container.childNodes);
    const oldCredits = container.querySelector(`:scope > .${CREDITS_CLASS}`);
    const lastOwned = oldCredits ?? previousLines[previousLines.length - 1].lyricElement;
    const trailing = children[children.indexOf(lastOwned) + 1] ?? null;
    const matches = matchLines(previousSignatures, nextSignatures);
    const kept = /* @__PURE__ */ new Set();
    const lines = [];
    const replaced = /* @__PURE__ */ new Map();
    const positions = /* @__PURE__ */ new Map();
    let previousCursor = 0;
    let unmatchedOld = [];
    const collectUnmatchedUntil = (end) => {
      unmatchedOld = previousLines.slice(previousCursor, end);
      previousCursor = end;
    };
    for (const [lineIndex, match] of matches.entries()) {
      if (match !== null) {
        const line2 = previousLines[match];
        previousCursor = match + 1;
        unmatchedOld = [];
        kept.add(line2);
        line2.lyricElement.dataset.lineNumber = String(lineIndex);
        applyLyricLanguage(line2.lyricElement, context.languages[lineIndex]);
        lines.push(line2);
        positions.set(line2, { position: line2.position, height: line2.height, motionOffset: 0 });
        continue;
      }
      if (unmatchedOld.length === 0) {
        const nextMatch = matches.slice(lineIndex).find((value) => value !== null);
        collectUnmatchedUntil(nextMatch ?? previousLines.length);
      }
      const line = buildLine(doc, lyrics, lineIndex, context);
      const standsFor = takeOverlapping(unmatchedOld, line);
      if (standsFor !== void 0) {
        replaced.set(line, standsFor);
        positions.set(line, {
          position: standsFor.position,
          height: standsFor.height,
          // A kept line finishes its own line scroll; this one starts where the line it replaced was.
          motionOffset: elementMotionOffsetPx(engine, standsFor.lyricElement)
        });
        if (decorationKeys.get(standsFor) === decorationKeys.get(line))
          moveDecorations(standsFor, line);
      }
      lines.push(line);
    }
    const dropped = previousLines.filter((line) => !kept.has(line));
    let following = oldCredits ?? trailing;
    for (let index = lines.length - 1; index >= 0; index--) {
      const element = lines[index].lyricElement;
      if (!kept.has(lines[index]))
        container.insertBefore(element, following);
      following = element;
    }
    replaceRenderedLines(engine, lines, dropped, replaced);
    for (const line of dropped)
      line.lyricElement.remove();
    writeContainerState(engine, container, lyrics, options, trailing);
    refreshInstrumentalImages(container, engine.window);
    return positions;
  }

  // node_modules/@braccato/core/dist/renderer.js
  var SEEK_EVENT = "braccato:seek";
  var DESTROYED_SET_LYRICS_LOG = "Lyrics were handed to a renderer that has been destroyed; nothing was built";
  var FONT_MEASURE_LOG = "The lines could not be re-measured after the document's faces loaded";
  var SCROLLABLE_OVERFLOW = /* @__PURE__ */ new Set(["auto", "scroll"]);
  function noop() {
  }
  function areLinesMeasurable(lines) {
    if (lines.length === 0)
      return true;
    return lines.some((line) => line.lyricElement.getClientRects().length > 0);
  }
  function findScrollElement(rendererWindow, mount) {
    for (let element = mount; element !== null; element = element.parentElement) {
      if (SCROLLABLE_OVERFLOW.has(rendererWindow.getComputedStyle(element).overflowY))
        return element;
    }
    if (mount === null)
      return null;
    return mount.ownerDocument.scrollingElement;
  }
  function withHostDefaults(overrides, rendererWindow, currentMount) {
    const given = overrides ?? {};
    let walkedMount;
    let walkedScrollElement = null;
    function scrollElementForCurrentMount() {
      const mount = currentMount();
      if (mount !== walkedMount) {
        walkedMount = mount;
        walkedScrollElement = findScrollElement(rendererWindow, mount);
      }
      return walkedScrollElement;
    }
    return {
      host: {
        isViewVisible: given.isViewVisible ?? (() => true),
        isLoaderActive: given.isLoaderActive ?? (() => false),
        syncAdState: given.syncAdState ?? (() => false),
        getScrollElement: given.getScrollElement ?? scrollElementForCurrentMount,
        setResumeAffordanceVisible: given.setResumeAffordanceVisible ?? noop,
        seek: given.seek ?? ((timeS) => {
          currentMount()?.dispatchEvent(new rendererWindow.CustomEvent(SEEK_EVENT, { detail: timeS, bubbles: true }));
        }),
        log: given.log ?? noop,
        onStageLayout: given.onStageLayout,
        debug: given.debug
      },
      forgetScrollElement() {
        walkedMount = void 0;
      }
    };
  }
  function createLyricsRenderer(rendererOptions) {
    const rendererDocument = rendererOptions.document;
    const rendererWindow = rendererOptions.window;
    let mount = rendererOptions.mount ?? null;
    let containerResizeObserver = null;
    let createdThemeStyleElement = null;
    let isDestroyed = false;
    let currentLyrics = [];
    let currentLanguage = "";
    const { host, forgetScrollElement } = withHostDefaults(rendererOptions.host, rendererWindow, () => mount);
    const engine = createAnimationEngineInstance(rendererDocument, rendererWindow, host, rendererOptions.layout ?? "scroll");
    let imageMediaQueries = [];
    const refreshImagePaint = () => refreshInstrumentalImages(engine.lyricsContainer, rendererWindow);
    function syncImagePaint() {
      if (imageHighlights.getBooleanValue() && imageMediaQueries.length === 0) {
        imageMediaQueries = ["(dynamic-range: high)", "(forced-colors: active)"].map((query) => rendererWindow.matchMedia(query));
        for (const query of imageMediaQueries)
          query.addEventListener("change", refreshImagePaint);
      } else if (!imageHighlights.getBooleanValue()) {
        for (const query of imageMediaQueries)
          query.removeEventListener("change", refreshImagePaint);
        imageMediaQueries = [];
      }
      refreshImagePaint();
    }
    function measure2(measureLines = true) {
      forgetScrollElement();
      if (relayout(engine, measureLines && areLinesMeasurable(getRenderedLines(engine))))
        retickAtLastTime(engine);
    }
    function stopObservingContainer() {
      containerResizeObserver?.disconnect();
      containerResizeObserver = null;
    }
    function clearBuiltView() {
      stopObservingContainer();
      engine.lyricsContainer?.remove();
      clearLyrics(engine);
      currentLyrics = [];
      currentLanguage = "";
    }
    function observeContainer(container) {
      stopObservingContainer();
      const observer = new rendererWindow.ResizeObserver((entries) => {
        const target = entries[entries.length - 1]?.target;
        if (!target)
          return;
        if (hasContainerResized(engine, target.clientWidth, target.clientHeight))
          measure2();
      });
      observer.observe(container);
      containerResizeObserver = observer;
    }
    function adoptThemeStyleSheet(css) {
      const existingElement = createdThemeStyleElement ?? rendererDocument.getElementById(CUSTOM_THEME_STYLE_ID);
      if (existingElement !== null) {
        if (existingElement.textContent !== css)
          existingElement.textContent = css;
        return;
      }
      const styleElement = rendererDocument.createElement("style");
      styleElement.id = CUSTOM_THEME_STYLE_ID;
      styleElement.textContent = css;
      rendererDocument.head.appendChild(styleElement);
      createdThemeStyleElement = styleElement;
    }
    const remeasureForViewport = () => measure2();
    rendererWindow.addEventListener("resize", remeasureForViewport);
    void rendererDocument.fonts.ready.then(() => {
      if (isDestroyed)
        return;
      measure2();
    }).catch((error) => host.log(FONT_MEASURE_LOG, error));
    return {
      setLyrics(lyrics, options) {
        if (isDestroyed) {
          host.log(DESTROYED_SET_LYRICS_LOG);
          return;
        }
        const nextMount = options?.mount ?? mount;
        if (!nextMount) {
          throw new Error("A lyrics renderer needs a mount: give one to createLyricsRenderer or to setLyrics");
        }
        const viewOptions = {
          language: options?.language,
          loaderVisible: options?.loaderVisible ?? false,
          noLyrics: options?.noLyrics ?? false,
          songwriters: options?.songwriters,
          songKey: options?.songKey
        };
        const scrollTopBefore = host.getScrollElement()?.scrollTop ?? 0;
        const swapped = swapLyrics(engine, nextMount, lyrics, viewOptions);
        if (swapped === null) {
          clearBuiltView();
          mount = nextMount;
          setLyrics(engine, nextMount, lyrics, viewOptions);
        }
        syncImagePaint();
        currentLyrics = lyrics;
        currentLanguage = normalizeLanguage(options?.language);
        measure2();
        if (swapped !== null) {
          settleSwappedLines(engine, swapped, scrollTopBefore);
        } else if (engine.lyricsContainer) {
          observeContainer(engine.lyricsContainer);
        }
      },
      setLanguage(language) {
        const normalized = normalizeLanguage(language);
        if (isDestroyed || currentLyrics.length === 0 || normalized === currentLanguage)
          return;
        currentLanguage = normalized;
        const languages = resolveLyricLanguages(currentLyrics, normalized);
        getRenderedLines(engine).forEach((line, index) => applyLyricLanguage(line.lyricElement, languages[index]));
        measure2();
      },
      setTheme(css) {
        if (isDestroyed)
          return false;
        const needsLyricRebuild = setThemeSettings(parseThemeConfig(css));
        adoptThemeStyleSheet(css);
        syncImagePaint();
        clearStyleCaches(engine);
        measure2();
        return needsLyricRebuild;
      },
      tick(currentTimeS, options) {
        if (isDestroyed)
          return "lyrics-missing";
        return tickView(engine, currentTimeS, resolveTickOptions(options));
      },
      relayout(measureLines = true) {
        if (isDestroyed)
          return;
        measure2(measureLines);
      },
      clear() {
        if (isDestroyed)
          return;
        clearBuiltView();
      },
      destroy() {
        if (isDestroyed)
          return;
        isDestroyed = true;
        clearBuiltView();
        createdThemeStyleElement?.remove();
        createdThemeStyleElement = null;
        rendererWindow.removeEventListener("resize", remeasureForViewport);
        for (const query of imageMediaQueries)
          query.removeEventListener("change", refreshImagePaint);
        imageMediaQueries = [];
        engine.destroy();
      },
      noteUserScroll() {
        if (isDestroyed)
          return;
        noteUserScroll(engine, hasUnsyncedLyrics(engine));
      },
      noteVisibilityChange() {
        if (isDestroyed)
          return;
        noteVisibilityChange(engine);
      },
      resumeAutoscroll() {
        if (isDestroyed)
          return;
        resetScrollResume(engine);
      },
      clearOnScreenLyrics() {
        if (isDestroyed)
          return false;
        return clearOnScreenLyrics(engine);
      },
      scheduleLyricPositionUpdate(isTicking, retick) {
        if (isDestroyed)
          return;
        scheduleLyricPositionUpdate(engine, () => isTicking() && areLinesMeasurable(getRenderedLines(engine)), retick);
      },
      retickFromPlaybackClock(buildOptions) {
        if (isDestroyed)
          return "lyrics-missing";
        return retickFromPlaybackClock(engine, buildOptions);
      },
      // All three answer for an emptied view. `container` and `lines` are the state clearing drops, so
      // they answer that way already; `syncType` is derived from lyrics that are gone and nothing
      // resets it, so the container is the term that says they are still there.
      get container() {
        return engine.lyricsContainer;
      },
      get lines() {
        return getRenderedLines(engine);
      },
      get syncType() {
        return engine.lyricsContainer === null ? "none" : getRenderedSyncType(engine);
      }
    };
  }

  // node_modules/@braccato/core/dist/element.js
  var TAG_NAME = "braccato-lyrics";
  var ALIAS_TAG_NAME = "better-lyrics";
  var CURRENT_TIME_ATTRIBUTE = "current-time";
  var LAYOUT_ATTRIBUTE = "layout";
  var PLAYING_ATTRIBUTE = "playing";
  var SOURCE_ATTRIBUTE = "source";
  var THEME_ATTRIBUTE = "theme";
  var MEDIA_CLOCK_EVENTS = ["play", "pause", "seeking", "seeked", "ratechange"];
  var MAX_CLOCK_CARRY_MS = 100;
  var LINE_CLICK_EVENT = "braccato:line-click";
  var LYRICS_LOADED_EVENT = "braccato:lyrics-loaded";
  var SCROLL_STATE_EVENT = "braccato:scroll-state";
  var STAGE_LAYOUT_EVENT = "braccato:stage-layout";
  var ERROR_EVENT = "braccato:error";
  var NO_BROWSING_CONTEXT_MESSAGE = "This element is in a document with no window, so there is nothing to build lyrics against";
  var THEME_DISAGREEMENT_MESSAGE = "Another lyrics element in this document was given a different theme, and the module's theme settings are shared, so both views render against whichever theme was applied last";
  var UNSYNCED_STAGE_MESSAGE = "A stage places lines by their time and these lyrics have none, so the stage shows nothing";
  var MISSING_STAGE_STYLESHEET_MESSAGE = "The stage container is still in the document flow, so @braccato/core/styles/stage.css is not loaded and every line stacks where it was built";
  var NON_MEDIA_SOURCE_MESSAGE = "The source given is not a media element in this element's document, so the lyrics have no clock to follow";
  var renderingElementsByDocument = /* @__PURE__ */ new WeakMap();
  function toError(thrown) {
    return thrown instanceof Error ? thrown : new Error(String(thrown), { cause: thrown });
  }
  function unresolvedSourceMessage(selector) {
    return `The source selector "${selector}" does not name a media element in this element's document, so the lyrics have no clock to follow`;
  }
  function isClockRunning(media) {
    return !media.paused && media.error === null;
  }
  function defineOnce(tagName, elementConstructor) {
    if (customElements.get(tagName) !== void 0)
      return;
    customElements.define(tagName, elementConstructor);
  }
  var BraccatoLyricsElement = class extends HTMLElement {
    static observedAttributes = [
      CURRENT_TIME_ATTRIBUTE,
      LAYOUT_ATTRIBUTE,
      PLAYING_ATTRIBUTE,
      SOURCE_ATTRIBUTE,
      THEME_ATTRIBUTE
    ];
    #renderer = null;
    // The document this element registered itself in, rather than whatever it is in now: adopting an
    // element into another document changes `ownerDocument` under the callback that has to take it
    // back out of the first one.
    #renderingDocument = null;
    #missingBrowsingContext = false;
    // Null until a consumer gives lyrics, which is not the same as being given none: an element that
    // was never given any leaves whatever it is mounted over alone.
    #lyrics = null;
    #lyricsOptions = {};
    #currentTimeS = 0;
    #playing = false;
    #tickOptions = {};
    #theme = "";
    #hostOverrides = {};
    #layout = "scroll";
    // The song the stage last reported on, so a theme that rebuilds the same lines stays quiet.
    #stageReportedLyrics = null;
    #source = null;
    // Non-null exactly while the element is listening to a media element, so there is no state where
    // one is remembered and its listeners are not.
    #media = null;
    // The last reading of the media clock, the frame it was taken on, and the rate it was taken at.
    // Null means the next frame takes a new one, which is what a seek or a rate change leaves behind.
    #clockAnchor = null;
    #frameHandle = null;
    // The window the pending frame was scheduled against rather than whatever the element is in now:
    // adopting an element into another document would leave the cancellation aimed at the wrong one.
    #frameWindow = null;
    // -- Properties --------------------------------------------
    /**
     * The song. An empty array clears the view, so a consumer between songs has a way to say so.
     */
    get lyrics() {
      return this.#lyrics;
    }
    set lyrics(lyrics) {
      this.#lyrics = lyrics;
      this.#applyLyrics();
    }
    /**
     * How the lines are built, beyond the lines themselves: whether a loader is still covering the
     * view, and whether these lyrics are a "not found" placeholder rather than a song. The second one
     * is what keeps passive scrolling off a one line message it would otherwise drift for the length
     * of the song.
     *
     * Read by the next build rather than causing one, so a consumer writes it beside `lyrics` rather
     * than instead of it, and writing both renders once.
     */
    get lyricsOptions() {
      return this.#lyricsOptions;
    }
    set lyricsOptions(options) {
      this.#lyricsOptions = options;
    }
    /**
     * The media element the lyrics follow, as a CSS selector resolved in this element's own document
     * or as the element itself. Setting it binds and null unbinds, and while it is bound the element
     * reads the clock rather than being told it: `currentTime` and `playing` become what it reports.
     *
     * Bound only while connected, the way the renderer is built only while connected, and a selector
     * is resolved again every time it is written and every time the element connects.
     */
    get source() {
      return this.#source;
    }
    set source(source) {
      this.#source = source;
      this.#bindSource();
    }
    /**
     * The media element `source` resolved to. Null whenever nothing is being followed, which is the
     * answer for a selector that matched nothing and for an element that is not connected.
     */
    get mediaElement() {
      return this.#media;
    }
    /**
     * Playback position in seconds, not milliseconds: the module ticks in seconds, and converting here
     * would leave the element and the renderer underneath it disagreeing about what a number means.
     * Writing it renders the view again, so whoever owns the clock drives the lyrics by writing this.
     *
     * While a media element is bound it is the one that owns the clock, so a write is dropped and this
     * keeps reporting what the binding last read. Dropped rather than reported: a consumer who left
     * their own frame loop running would otherwise be told about it sixty times a second.
     */
    get currentTime() {
      return this.#currentTimeS;
    }
    set currentTime(currentTimeS) {
      if (this.#media !== null)
        return;
      this.#currentTimeS = currentTimeS;
      this.#tick();
    }
    /** An output rather than an input while a media element is bound, exactly as `currentTime` is. */
    get playing() {
      return this.#playing;
    }
    set playing(playing) {
      if (this.#media !== null)
        return;
      this.#playing = playing;
      this.#tick();
    }
    /**
     * The rest of a tick: the user offsets the clock is matched against, whether passive scrolling is
     * switched on for unsynced lyrics, and the timestamp of the player snapshot the clock came from.
     *
     * That last one matters beyond this element. The playback clock the module compares a tick
     * against is module scope, so an element sharing a realm with another view has to be given the
     * same snapshot timestamps that view is, or every tick reads as a jump away from the other one.
     *
     * Read by the next tick rather than causing one, so a consumer that writes these and the clock on
     * the same frame renders the view once rather than twice.
     */
    get tickOptions() {
      return this.#tickOptions;
    }
    set tickOptions(options) {
      this.#tickOptions = options;
    }
    /**
     * A compiled stylesheet. Its `blyrics-*` comments configure the module and the sheet itself goes
     * into this element's document. An empty one puts every setting back to its default, and is
     * applied like any other: the settings are module scope, so an element that applied nothing would
     * render against whatever the last theme in that bundle left behind. What that costs is that
     * connecting an element nobody gave a theme empties the theme element already in its document.
     */
    get theme() {
      return this.#theme;
    }
    set theme(css) {
      this.#theme = css;
      this.#applyTheme();
    }
    /**
     * Overrides for anything the renderer asks of its surroundings. Every member has a default, so a
     * consumer with nothing to say leaves this alone. Writing it while connected rebuilds the view:
     * the renderer is handed its host once, when it is created.
     */
    get host() {
      return this.#hostOverrides;
    }
    set host(overrides) {
      this.#hostOverrides = overrides;
      if (this.#renderer === null)
        return;
      this.#destroyRenderer();
      this.#build();
    }
    /**
     * `"stage"` shows only the lines being sung, for subtitles over a video, and fills the nearest
     * positioned ancestor. Anything else scrolls. Writing it while connected rebuilds the view: the
     * renderer is handed its layout once, when it is created.
     */
    get layout() {
      return this.#layout;
    }
    set layout(layout) {
      const next = layout === "stage" ? "stage" : "scroll";
      if (next === this.#layout)
        return;
      this.#layout = next;
      if (this.#renderer === null)
        return;
      this.#destroyRenderer();
      this.#build();
    }
    /**
     * The renderer underneath, for a consumer who outgrows the element. Null while disconnected, and a
     * different one after every reconnection.
     */
    get renderer() {
      return this.#renderer;
    }
    /**
     * What the element is doing, asked rather than listened for. `theme-conflict` is the one that says
     * the view is on the screen but not necessarily the way it was asked for: the theme settings are
     * module scope, so a document with two elements holding different themes renders both against
     * whichever was applied last.
     *
     * A `source` that named nothing to follow is deliberately not one of these. The element is still
     * rendering, and a status saying otherwise would trade one true answer for another. What a
     * consumer who was not listening for the error reads instead is `mediaElement`, which is null
     * while `source` still holds the selector it could not resolve.
     */
    get status() {
      if (this.#renderer === null)
        return this.#missingBrowsingContext ? "no-browsing-context" : "idle";
      if (this.#isUnsyncedOnStage(this.#renderer))
        return "unsynced-on-stage";
      return this.#disagreeingPeers().length > 0 ? "theme-conflict" : "rendering";
    }
    // -- Lifecycle --------------------------------------------
    connectedCallback() {
      this.#upgradeProperty("lyricsOptions");
      this.#upgradeProperty("lyrics");
      this.#upgradeProperty("tickOptions");
      this.#upgradeProperty("currentTime");
      this.#upgradeProperty("playing");
      this.#upgradeProperty("theme");
      this.#upgradeProperty("host");
      this.#upgradeProperty("layout");
      this.#upgradeProperty("source");
      this.#build();
      this.#bindSource();
    }
    disconnectedCallback() {
      const peers = this.#peers();
      this.#unbindMedia();
      this.#destroyRenderer();
      this.#missingBrowsingContext = false;
      for (const peer of peers) {
        peer.#applyTheme();
      }
    }
    attributeChangedCallback(name, _oldValue, newValue) {
      if (name === CURRENT_TIME_ATTRIBUTE) {
        const currentTimeS = Number.parseFloat(newValue ?? "");
        if (!Number.isNaN(currentTimeS))
          this.currentTime = currentTimeS;
        return;
      }
      if (name === LAYOUT_ATTRIBUTE) {
        this.layout = newValue === "stage" ? "stage" : "scroll";
        return;
      }
      if (name === PLAYING_ATTRIBUTE) {
        this.playing = newValue !== null;
        return;
      }
      if (name === SOURCE_ATTRIBUTE) {
        this.source = newValue;
        return;
      }
      if (name === THEME_ATTRIBUTE) {
        this.theme = newValue ?? "";
      }
    }
    // -- Building --------------------------------------------
    /**
     * A throw from inside the module while the view is being built is the one thing `braccato:error`
     * deliberately does not cover. Nothing here catches it, so it comes out of `connectedCallback` and
     * the page reports it as an uncaught error with the stack it happened on, which is worth more to
     * whoever has to fix it than an event carrying the same error second hand.
     */
    #build() {
      if (this.#renderer !== null)
        return;
      const view2 = this.ownerDocument.defaultView;
      this.#missingBrowsingContext = view2 === null;
      if (view2 === null) {
        this.#emitError("connect", new Error(NO_BROWSING_CONTEXT_MESSAGE));
        return;
      }
      this.#renderer = createLyricsRenderer({
        document: this.ownerDocument,
        window: view2,
        mount: this,
        host: this.#hostForRenderer(),
        layout: this.#layout
      });
      this.#joinDocument();
      this.#applyTheme();
      this.#applyLyrics();
    }
    #destroyRenderer() {
      this.#renderer?.destroy();
      this.#renderer = null;
      this.#stageReportedLyrics = null;
      this.#leaveDocument();
    }
    /**
     * The consumer's host with the two members the events are read off wrapped rather than replaced,
     * so a consumer who wrote one is still called and the event fires either way.
     */
    #hostForRenderer() {
      const overrides = this.#hostOverrides;
      return {
        ...overrides,
        seek: (timeS) => {
          overrides.seek?.(timeS);
          if (this.#media !== null)
            this.#media.currentTime = timeS;
          this.#emit(LINE_CLICK_EVENT, { timeS });
        },
        setResumeAffordanceVisible: (visible) => {
          overrides.setResumeAffordanceVisible?.(visible);
          this.#emit(SCROLL_STATE_EVENT, { userScrolling: visible });
        },
        onStageLayout: (box) => {
          overrides.onStageLayout?.(box);
          this.#emit(STAGE_LAYOUT_EVENT, { box });
        }
      };
    }
    #applyLyrics() {
      const renderer = this.#renderer;
      const lyrics = this.#lyrics;
      if (renderer === null || lyrics === null)
        return;
      try {
        if (lyrics.length === 0) {
          renderer.clear();
        } else {
          renderer.setLyrics(lyrics, this.#lyricsOptions);
        }
      } catch (thrown) {
        this.#emitError("lyrics", toError(thrown));
        return;
      }
      this.#emit(LYRICS_LOADED_EVENT, {
        lineCount: renderer.lines.length,
        syncType: renderer.syncType
      });
      this.#reportStageProblems(renderer);
      this.#tick();
    }
    #isUnsyncedOnStage(renderer) {
      return this.#layout === "stage" && renderer.lines.length > 0 && renderer.syncType === "none";
    }
    /** Both leave an empty or broken stage behind with nothing thrown, so nobody would hear of them. */
    #reportStageProblems(renderer) {
      const container = renderer.container;
      const view2 = this.ownerDocument.defaultView;
      if (this.#layout !== "stage" || container === null || view2 === null)
        return;
      if (this.#lyrics === this.#stageReportedLyrics)
        return;
      this.#stageReportedLyrics = this.#lyrics;
      if (this.#isUnsyncedOnStage(renderer))
        this.#emitError("layout", new Error(UNSYNCED_STAGE_MESSAGE));
      view2.requestAnimationFrame(() => {
        if (this.#renderer !== renderer || renderer.container !== container)
          return;
        if (view2.getComputedStyle(container).position === "absolute")
          return;
        this.#emitError("layout", new Error(MISSING_STAGE_STYLESHEET_MESSAGE));
      });
    }
    #applyTheme() {
      const renderer = this.#renderer;
      if (renderer === null)
        return;
      let needsLyricRebuild = false;
      try {
        needsLyricRebuild = renderer.setTheme(this.#theme);
      } catch (thrown) {
        this.#emitError("theme", toError(thrown));
        return;
      }
      this.#reportThemeDisagreement();
      if (needsLyricRebuild && renderer.container !== null)
        this.#applyLyrics();
    }
    #tick() {
      const renderer = this.#renderer;
      if (renderer === null || renderer.container === null)
        return;
      const boundRate = this.#media === null ? void 0 : this.#media.playbackRate;
      renderer.tick(this.#currentTimeS, {
        ...this.#tickOptions,
        ...boundRate === void 0 ? {} : { playbackRate: boundRate },
        isPlaying: this.#playing
      });
    }
    #upgradeProperty(name) {
      const element = this;
      if (!Object.hasOwn(element, name))
        return;
      const value = element[name];
      Reflect.deleteProperty(element, name);
      element[name] = value;
    }
    // -- Following a media element --------------------------------------------
    /**
     * Binds whatever `source` names now, unbinding first, so one call is also how the element moves
     * from one media element to another and leaves nothing behind on the first.
     *
     * Bound only while there is a view to drive. A disconnected element holds no renderer, and a
     * clock feeding nothing is a listener and a frame that nobody asked for.
     */
    #bindSource() {
      this.#unbindMedia();
      if (this.#renderer === null)
        return;
      const media = this.#resolveSource();
      if (media === null)
        return;
      this.#media = media;
      for (const type of MEDIA_CLOCK_EVENTS) {
        media.addEventListener(type, this.#handleMediaClockEvent);
      }
      this.#driveFromMedia();
      this.#syncFrameLoop();
    }
    #unbindMedia() {
      this.#cancelFrame();
      const media = this.#media;
      this.#media = null;
      this.#clockAnchor = null;
      if (media === null)
        return;
      for (const type of MEDIA_CLOCK_EVENTS) {
        media.removeEventListener(type, this.#handleMediaClockEvent);
      }
    }
    #resolveSource() {
      const source = this.#source;
      if (source === null)
        return null;
      const view2 = this.ownerDocument.defaultView;
      if (typeof source !== "string") {
        if (view2 !== null && source instanceof view2.HTMLMediaElement)
          return source;
        this.#emitError("source", new Error(NON_MEDIA_SOURCE_MESSAGE));
        return null;
      }
      let matched;
      try {
        matched = this.ownerDocument.querySelector(source);
      } catch (thrown) {
        this.#emitError("source", toError(thrown));
        return null;
      }
      if (view2 === null || !(matched instanceof view2.HTMLMediaElement)) {
        this.#emitError("source", new Error(unresolvedSourceMessage(source)));
        return null;
      }
      return matched;
    }
    // One handler for all of them, because what each event means to this element is the same thing:
    // the clock moved, changed speed or stopped, and the reading being carried forward is stale.
    #handleMediaClockEvent = () => {
      this.#driveFromMedia();
      this.#syncFrameLoop();
    };
    #driveFromMedia() {
      const media = this.#media;
      if (media === null)
        return;
      this.#clockAnchor = null;
      this.#drive(media.currentTime, isClockRunning(media));
    }
    #drive(currentTimeS, playing) {
      this.#currentTimeS = currentTimeS;
      this.#playing = playing;
      this.#tick();
    }
    /**
     * A frame runs only while a bound clock is running against a view, so a stopped one costs
     * nothing. The view is a term of that rather than an assumption: `connectedCallback` orders its
     * build before its bind so a build that threw leaves no loop behind, and a `host` rewrite whose
     * rebuild throws is the one road left to a live binding with no renderer under it.
     */
    #syncFrameLoop() {
      if (this.#renderer !== null && this.#media !== null && this.#playing) {
        this.#scheduleFrame();
        return;
      }
      this.#cancelFrame();
    }
    #scheduleFrame() {
      if (this.#frameHandle !== null)
        return;
      const view2 = this.ownerDocument.defaultView;
      if (view2 === null)
        return;
      this.#frameWindow = view2;
      this.#frameHandle = view2.requestAnimationFrame(this.#renderFrame);
    }
    #cancelFrame() {
      if (this.#frameHandle === null)
        return;
      this.#frameWindow?.cancelAnimationFrame(this.#frameHandle);
      this.#frameHandle = null;
      this.#frameWindow = null;
    }
    #renderFrame = (frameTimeMs) => {
      this.#frameHandle = null;
      this.#frameWindow = null;
      const media = this.#media;
      if (media === null)
        return;
      if (isClockRunning(media)) {
        this.#drive(this.#carriedClock(media, frameTimeMs), true);
      } else {
        this.#driveFromMedia();
      }
      this.#syncFrameLoop();
    };
    /**
     * Where the song is on this frame. A reading the media element has not refreshed is carried
     * forward at the rate it was taken at, which is what keeps a binding honest at any playback rate
     * rather than only at 1x, and what turns a clock that only updates once per presented frame into
     * one the lyrics can run against.
     */
    #carriedClock(media, frameTimeMs) {
      const mediaTimeS = media.currentTime;
      const anchor = this.#clockAnchor;
      if (anchor === null || anchor.mediaTimeS !== mediaTimeS) {
        this.#clockAnchor = { mediaTimeS, frameTimeMs, rate: media.playbackRate };
        return mediaTimeS;
      }
      const carriedMs = Math.min(Math.max(frameTimeMs - anchor.frameTimeMs, 0), MAX_CLOCK_CARRY_MS);
      return anchor.mediaTimeS + carriedMs * anchor.rate / 1e3;
    }
    // -- More than one view in a document --------------------------------------------
    /**
     * The module's theme settings are module scope, so two views in one realm render against whichever
     * theme either of them was applied last, and two in one document write the same theme element as
     * well. Two views handed the same theme are not affected by any of that and render correctly, so
     * that is the line: a second element builds, and what is reported is the disagreement rather than
     * the company.
     *
     * Both sides are told, because the element that diverged is not the one that is now rendering
     * against a theme it never asked for.
     */
    #reportThemeDisagreement() {
      const disagreeing = this.#disagreeingPeers();
      if (disagreeing.length === 0)
        return;
      const error = new Error(THEME_DISAGREEMENT_MESSAGE);
      this.#emitError("conflict", error);
      for (const peer of disagreeing) {
        peer.#emitError("conflict", error);
      }
    }
    #peers() {
      const elementDocument = this.#renderingDocument;
      if (elementDocument === null)
        return [];
      const rendering = renderingElementsByDocument.get(elementDocument);
      if (rendering === void 0)
        return [];
      return [...rendering].filter((element) => element !== this);
    }
    #disagreeingPeers() {
      return this.#peers().filter((element) => element.#theme !== this.#theme);
    }
    #joinDocument() {
      const elementDocument = this.ownerDocument;
      const rendering = renderingElementsByDocument.get(elementDocument) ?? /* @__PURE__ */ new Set();
      renderingElementsByDocument.set(elementDocument, rendering);
      rendering.add(this);
      this.#renderingDocument = elementDocument;
    }
    #leaveDocument() {
      const elementDocument = this.#renderingDocument;
      if (elementDocument === null)
        return;
      this.#renderingDocument = null;
      renderingElementsByDocument.get(elementDocument)?.delete(this);
    }
    // -- Events --------------------------------------------
    #emit(type, detail) {
      const EventConstructor = this.ownerDocument.defaultView?.CustomEvent ?? CustomEvent;
      this.dispatchEvent(new EventConstructor(type, { detail, bubbles: true, composed: true }));
    }
    #emitError(phase, error) {
      queueMicrotask(() => {
        this.#emit(ERROR_EVENT, { phase, error });
      });
    }
  };
  var BetterLyricsElement = class extends BraccatoLyricsElement {
  };
  defineOnce(TAG_NAME, BraccatoLyricsElement);
  defineOnce(ALIAS_TAG_NAME, BetterLyricsElement);

  // node_modules/@braccato/rics/dist/index.js
  var j = ((t) => (t.SYNTAX_ERROR = "SYNTAX_ERROR", t.UNEXPECTED_TOKEN = "UNEXPECTED_TOKEN", t.UNCLOSED_BLOCK = "UNCLOSED_BLOCK", t.UNCLOSED_STRING = "UNCLOSED_STRING", t.UNDEFINED_VARIABLE = "UNDEFINED_VARIABLE", t.INVALID_VARIABLE_NAME = "INVALID_VARIABLE_NAME", t.UNDEFINED_FUNCTION = "UNDEFINED_FUNCTION", t.UNDEFINED_MIXIN = "UNDEFINED_MIXIN", t.WRONG_ARG_COUNT = "WRONG_ARG_COUNT", t.MISSING_RETURN = "MISSING_RETURN", t.INVALID_LOOP_RANGE = "INVALID_LOOP_RANGE", t.MAX_ITERATIONS = "MAX_ITERATIONS", t.MAX_OUTPUT_RULES = "MAX_OUTPUT_RULES", t.MAX_NESTING_DEPTH = "MAX_NESTING_DEPTH", t.MAX_INPUT_SIZE = "MAX_INPUT_SIZE", t.TIMEOUT = "TIMEOUT", t.TYPE_ERROR = "TYPE_ERROR", t.INVALID_UNIT = "INVALID_UNIT", t.DIVISION_BY_ZERO = "DIVISION_BY_ZERO", t))(j || {});
  var H = [1, 10, 100, 1e3];
  var J = Math.PI / 180;
  var Q = 180 / Math.PI;
  var tt = 2.4;
  var et = 1 / 2.4;
  var it = /^oklch\s*\(\s*([\d.]+)(%?)\s+([\d.]+)\s+([\d.]+)(?:deg)?\s*(?:\/\s*([\d.]+)(%?))?\s*\)$/;
  var st = /^#([0-9a-f]{3,8})$/i;
  var rt = /^rgba?\s*\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*(?:,\s*([\d.]+))?\s*\)$/;
  var at = { black: [0, 0, 0], white: [255, 255, 255], red: [255, 0, 0], green: [0, 128, 0], blue: [0, 0, 255], yellow: [255, 255, 0], cyan: [0, 255, 255], magenta: [255, 0, 255], gray: [128, 128, 128], grey: [128, 128, 128], silver: [192, 192, 192], maroon: [128, 0, 0], olive: [128, 128, 0], lime: [0, 255, 0], aqua: [0, 255, 255], teal: [0, 128, 128], navy: [0, 0, 128], fuchsia: [255, 0, 255], purple: [128, 0, 128], orange: [255, 165, 0], pink: [255, 192, 203], brown: [165, 42, 42], transparent: [0, 0, 0] };
  function U(t) {
    let e = Math.round(Math.max(0, Math.min(255, t))).toString(16);
    return e.length === 1 ? "0" + e : e;
  }
  function v(t, e) {
    let i = H[e];
    return Math.round(t * i) / i;
  }
  function L(t) {
    return t = t / 255, t <= 0.04045 ? t / 12.92 : Math.pow((t + 0.055) / 1.055, tt);
  }
  function D(t) {
    return t <= 0 ? 0 : t >= 1 ? 255 : Math.round((t <= 31308e-7 ? 12.92 * t : 1.055 * Math.pow(t, et) - 0.055) * 255);
  }
  function nt(t, e, i) {
    t /= 255, e /= 255, i /= 255;
    let s = Math.max(t, e, i), r = Math.min(t, e, i), n = (s + r) / 2, a = 0, l = 0;
    if (s !== r) {
      let h = s - r;
      switch (l = n > 0.5 ? h / (2 - s - r) : h / (s + r), s) {
        case t:
          a = ((e - i) / h + (e < i ? 6 : 0)) * 60;
          break;
        case e:
          a = ((i - t) / h + 2) * 60;
          break;
        case i:
          a = ((t - e) / h + 4) * 60;
          break;
      }
    }
    return [a, l * 100, n * 100];
  }
  function lt(t, e, i) {
    let s = L(t), r = L(e), n = L(i), a = Math.cbrt(0.4122214708 * s + 0.5363325363 * r + 0.0514459929 * n), l = Math.cbrt(0.2119034982 * s + 0.6806995451 * r + 0.1073969566 * n), h = Math.cbrt(0.0883024619 * s + 0.2817188376 * r + 0.6299787005 * n), u = 0.2104542553 * a + 0.793617785 * l - 0.0040720468 * h, c = 1.9779984951 * a - 2.428592205 * l + 0.4505937099 * h, p = 0.0259040371 * a + 0.7827717662 * l - 0.808675766 * h, o = Math.sqrt(c * c + p * p), f = Math.atan2(p, c) * Q;
    return f < 0 && (f += 360), [u, o, f];
  }
  function ut(t) {
    let { r: e, g: i, b: s, a: r, format: n, original: a } = t;
    if (a) return a;
    switch (n) {
      case "oklch": {
        let [l, h, u] = lt(e, i, s);
        return r === 1 ? `oklch(${v(l * 100, 1)}% ${v(h, 3)} ${v(u, 3)})` : `oklch(${v(l * 100, 1)}% ${v(h, 3)} ${v(u, 3)} / ${v(r, 2)})`;
      }
      case "hsl": {
        let [l, h, u] = nt(e, i, s);
        return r === 1 ? `hsl(${v(l, 1)}, ${v(h, 1)}%, ${v(u, 1)}%)` : `hsla(${v(l, 1)}, ${v(h, 1)}%, ${v(u, 1)}%, ${v(r, 2)})`;
      }
      case "rgb":
        return r === 1 ? `rgb(${Math.round(e)}, ${Math.round(i)}, ${Math.round(s)})` : `rgba(${Math.round(e)}, ${Math.round(i)}, ${Math.round(s)}, ${v(r, 2)})`;
      default:
        return r === 1 ? `#${U(e)}${U(i)}${U(s)}` : `rgba(${Math.round(e)}, ${Math.round(i)}, ${Math.round(s)}, ${v(r, 2)})`;
    }
  }
  function E(t) {
    switch (t.type) {
      case "number":
        if (Number.isInteger(t.value)) return `${t.value}${t.unit}`;
        let e = Math.round(t.value * 1e6) / 1e6, i = e.toString();
        return i.includes("e") || i.includes("E") ? `${e.toFixed(10).replace(/\.?0+$/, "")}${t.unit}` : `${e}${t.unit}`;
      case "string":
        return t.quoted ? `"${t.value}"` : t.value;
      case "color":
        return ut(t);
      case "boolean":
        return t.value ? "true" : "false";
      case "list":
        return t.values.map(E).join(t.separator === "," ? ", " : " ");
      case "map":
        let s = [];
        return t.entries.forEach((r, n) => {
          s.push(`${n}: ${E(r)}`);
        }), `(${s.join(", ")})`;
      case "null":
        return "null";
    }
  }
  function ht(t, e, i) {
    let s = i * J, r = e * Math.cos(s), n = e * Math.sin(s), a = t + 0.3963377774 * r + 0.2158037573 * n, l = t - 0.1055613458 * r - 0.0638541728 * n, h = t - 0.0894841775 * r - 1.291485548 * n, u = a * a * a, c = l * l * l, p = h * h * h;
    return [D(4.0767416621 * u - 3.3077115913 * c + 0.2309699292 * p), D(-1.2684380046 * u + 2.6097574011 * c - 0.3413193965 * p), D(-0.0041960863 * u - 0.7034186147 * c + 1.707614701 * p)];
  }
  function K(t) {
    let e = t.trim().toLowerCase(), i = at[e];
    if (i) return { type: "color", r: i[0], g: i[1], b: i[2], a: e === "transparent" ? 0 : 1, format: "hex", original: e };
    let s = e.match(st);
    if (s) {
      let a = s[1], l, h, u, c = 1;
      if (a.length === 3) l = parseInt(a[0] + a[0], 16), h = parseInt(a[1] + a[1], 16), u = parseInt(a[2] + a[2], 16);
      else if (a.length === 4) l = parseInt(a[0] + a[0], 16), h = parseInt(a[1] + a[1], 16), u = parseInt(a[2] + a[2], 16), c = parseInt(a[3] + a[3], 16) / 255;
      else if (a.length === 6) l = parseInt(a.slice(0, 2), 16), h = parseInt(a.slice(2, 4), 16), u = parseInt(a.slice(4, 6), 16);
      else if (a.length === 8) l = parseInt(a.slice(0, 2), 16), h = parseInt(a.slice(2, 4), 16), u = parseInt(a.slice(4, 6), 16), c = parseInt(a.slice(6, 8), 16) / 255;
      else return null;
      return { type: "color", r: l, g: h, b: u, a: c, format: "hex" };
    }
    let r = e.match(rt);
    if (r) return { type: "color", r: parseInt(r[1], 10), g: parseInt(r[2], 10), b: parseInt(r[3], 10), a: r[4] ? parseFloat(r[4]) : 1, format: "rgb" };
    let n = e.match(it);
    if (n) {
      let a = parseFloat(n[1]);
      n[2] === "%" && (a = a / 100);
      let l = parseFloat(n[3]), h = parseFloat(n[4]), u = 1;
      n[5] && (u = parseFloat(n[5]), n[6] === "%" && (u = u / 100));
      let [c, p, o] = ht(a, l, h);
      return { type: "color", r: c, g: p, b: o, a: u, format: "oklch" };
    }
    return null;
  }
  function m(t, e = 0) {
    if (t.type === "number") return t.value;
    if (t.type === "string") {
      let i = parseFloat(t.value);
      return isNaN(i) ? e : i;
    }
    return e;
  }
  function k(t) {
    return t.type === "color" ? t : t.type === "string" ? K(t.value) : null;
  }
  function y(t) {
    return E(t).replace(/^["']|["']$/g, "");
  }
  function S(t, e, i) {
    t = (t % 360 + 360) % 360, e = Math.max(0, Math.min(100, e)) / 100, i = Math.max(0, Math.min(100, i)) / 100;
    let s = (1 - Math.abs(2 * i - 1)) * e, r = s * (1 - Math.abs(t / 60 % 2 - 1)), n = i - s / 2, a = 0, l = 0, h = 0;
    return t < 60 ? (a = s, l = r, h = 0) : t < 120 ? (a = r, l = s, h = 0) : t < 180 ? (a = 0, l = s, h = r) : t < 240 ? (a = 0, l = r, h = s) : t < 300 ? (a = r, l = 0, h = s) : (a = s, l = 0, h = r), [Math.round((a + n) * 255), Math.round((l + n) * 255), Math.round((h + n) * 255)];
  }
  function N(t, e, i) {
    t /= 255, e /= 255, i /= 255;
    let s = Math.max(t, e, i), r = Math.min(t, e, i), n = (s + r) / 2, a = 0, l = 0;
    if (s !== r) {
      let h = s - r;
      switch (l = n > 0.5 ? h / (2 - s - r) : h / (s + r), s) {
        case t:
          a = ((e - i) / h + (e < i ? 6 : 0)) * 60;
          break;
        case e:
          a = ((i - t) / h + 2) * 60;
          break;
        case i:
          a = ((t - e) / h + 4) * 60;
          break;
      }
    }
    return [a, l * 100, n * 100];
  }
  function X(t, e, i = false) {
    let [s, r, n] = N(t.r, t.g, t.b), a = i ? Math.max(0, n - e) : Math.min(100, n + e), [l, h, u] = S(s, r, a);
    return { type: "color", r: l, g: h, b: u, a: t.a, format: t.format };
  }
  function C(t, e, i = false) {
    let [s, r, n] = N(t.r, t.g, t.b), a = i ? Math.max(0, r - e) : Math.min(100, r + e), [l, h, u] = S(s, a, n);
    return { type: "color", r: l, g: h, b: u, a: t.a, format: t.format };
  }
  var F = { lighten(t) {
    let e = k(t[0]), i = m(t[1], 10);
    return e ? X(e, i) : t[0];
  }, darken(t) {
    let e = k(t[0]), i = m(t[1], 10);
    return e ? X(e, i, true) : t[0];
  }, saturate(t) {
    let e = k(t[0]), i = m(t[1], 10);
    return e ? C(e, i) : t[0];
  }, desaturate(t) {
    let e = k(t[0]), i = m(t[1], 10);
    return e ? C(e, i, true) : t[0];
  }, "adjust-hue"(t) {
    let e = k(t[0]), i = m(t[1], 0);
    if (!e) return t[0];
    let [s, r, n] = N(e.r, e.g, e.b), [a, l, h] = S(s + i, r, n);
    return { type: "color", r: a, g: l, b: h, a: e.a, format: e.format };
  }, rgba(t) {
    if (t.length === 2) {
      let n = k(t[0]), a = m(t[1], 1);
      return n ? { type: "color", r: n.r, g: n.g, b: n.b, a, format: n.format } : t[0];
    }
    let e = Math.round(m(t[0], 0)), i = Math.round(m(t[1], 0)), s = Math.round(m(t[2], 0)), r = t[3] ? m(t[3], 1) : 1;
    return { type: "color", r: e, g: i, b: s, a: r, format: "rgb" };
  }, rgb(t) {
    let e = Math.round(m(t[0], 0)), i = Math.round(m(t[1], 0)), s = Math.round(m(t[2], 0));
    return { type: "color", r: e, g: i, b: s, a: 1, format: "rgb" };
  }, hsl(t) {
    let e = m(t[0], 0), i = m(t[1], 0), s = m(t[2], 0), [r, n, a] = S(e, i, s);
    return { type: "color", r, g: n, b: a, a: 1, format: "hsl" };
  }, hsla(t) {
    let e = m(t[0], 0), i = m(t[1], 0), s = m(t[2], 0), r = t[3] ? m(t[3], 1) : 1, [n, a, l] = S(e, i, s);
    return { type: "color", r: n, g: a, b: l, a: r, format: "hsl" };
  }, mix(t) {
    let e = k(t[0]), i = k(t[1]), s = t[2] ? m(t[2], 50) / 100 : 0.5;
    if (!e || !i) return t[0];
    let r = s * 2 - 1, n = e.a - i.a, a = ((r * n === -1 ? r : (r + n) / (1 + r * n)) + 1) / 2, l = 1 - a;
    return { type: "color", r: Math.round(e.r * a + i.r * l), g: Math.round(e.g * a + i.g * l), b: Math.round(e.b * a + i.b * l), a: e.a * s + i.a * (1 - s), format: e.format };
  }, red(t) {
    var e;
    return { type: "number", value: ((e = k(t[0])) == null ? void 0 : e.r) ?? 0, unit: "" };
  }, green(t) {
    var e;
    return { type: "number", value: ((e = k(t[0])) == null ? void 0 : e.g) ?? 0, unit: "" };
  }, blue(t) {
    var e;
    return { type: "number", value: ((e = k(t[0])) == null ? void 0 : e.b) ?? 0, unit: "" };
  }, alpha(t) {
    var e;
    return { type: "number", value: ((e = k(t[0])) == null ? void 0 : e.a) ?? 1, unit: "" };
  }, opacity(t) {
    var e;
    return { type: "number", value: ((e = k(t[0])) == null ? void 0 : e.a) ?? 1, unit: "" };
  }, hue(t) {
    let e = k(t[0]);
    if (!e) return { type: "number", value: 0, unit: "deg" };
    let [i] = N(e.r, e.g, e.b);
    return { type: "number", value: i, unit: "deg" };
  }, saturation(t) {
    let e = k(t[0]);
    if (!e) return { type: "number", value: 0, unit: "%" };
    let [, i] = N(e.r, e.g, e.b);
    return { type: "number", value: i, unit: "%" };
  }, lightness(t) {
    let e = k(t[0]);
    if (!e) return { type: "number", value: 0, unit: "%" };
    let [, , i] = N(e.r, e.g, e.b);
    return { type: "number", value: i, unit: "%" };
  }, complement(t) {
    let e = k(t[0]);
    if (!e) return t[0];
    let [i, s, r] = N(e.r, e.g, e.b), [n, a, l] = S(i + 180, s, r);
    return { type: "color", r: n, g: a, b: l, a: e.a, format: e.format };
  }, invert(t) {
    let e = k(t[0]);
    return e ? { type: "color", r: 255 - e.r, g: 255 - e.g, b: 255 - e.b, a: e.a, format: e.format } : t[0];
  }, grayscale(t) {
    let e = k(t[0]);
    return e ? C(e, 100, true) : t[0];
  }, percentage(t) {
    return { type: "number", value: m(t[0], 0) * 100, unit: "%" };
  }, round(t) {
    let e = m(t[0], 0), i = t[0].type === "number" ? t[0].unit : "";
    return { type: "number", value: Math.round(e), unit: i };
  }, ceil(t) {
    let e = m(t[0], 0), i = t[0].type === "number" ? t[0].unit : "";
    return { type: "number", value: Math.ceil(e), unit: i };
  }, floor(t) {
    let e = m(t[0], 0), i = t[0].type === "number" ? t[0].unit : "";
    return { type: "number", value: Math.floor(e), unit: i };
  }, abs(t) {
    let e = m(t[0], 0), i = t[0].type === "number" ? t[0].unit : "";
    return { type: "number", value: Math.abs(e), unit: i };
  }, min(t) {
    var r;
    let e = t.map((n) => m(n, 1 / 0)), i = e.indexOf(Math.min(...e)), s = ((r = t[i]) == null ? void 0 : r.type) === "number" ? t[i].unit : "";
    return { type: "number", value: Math.min(...e), unit: s };
  }, max(t) {
    var r;
    let e = t.map((n) => m(n, -1 / 0)), i = e.indexOf(Math.max(...e)), s = ((r = t[i]) == null ? void 0 : r.type) === "number" ? t[i].unit : "";
    return { type: "number", value: Math.max(...e), unit: s };
  }, random(t) {
    let e = t.length > 0 ? m(t[0], 1) : 1;
    return e <= 1 ? { type: "number", value: Math.random(), unit: "" } : { type: "number", value: Math.floor(Math.random() * e) + 1, unit: "" };
  }, unit(t) {
    return t[0].type === "number" ? { type: "string", value: t[0].unit, quoted: true } : { type: "string", value: "", quoted: true };
  }, unitless(t) {
    return t[0].type === "number" ? { type: "boolean", value: t[0].unit === "" } : { type: "boolean", value: true };
  }, "str-length"(t) {
    return { type: "number", value: y(t[0]).length, unit: "" };
  }, "str-slice"(t) {
    let e = y(t[0]), i = Math.floor(m(t[1], 1)) - 1, s = t[2] ? Math.floor(m(t[2], e.length)) : e.length;
    return { type: "string", value: e.slice(i, s), quoted: false };
  }, "str-index"(t) {
    let e = y(t[0]), i = y(t[1]), s = e.indexOf(i);
    return { type: "number", value: s === -1 ? 0 : s + 1, unit: "" };
  }, "str-insert"(t) {
    let e = y(t[0]), i = y(t[1]), s = Math.floor(m(t[2], 1)) - 1;
    return { type: "string", value: e.slice(0, s) + i + e.slice(s), quoted: false };
  }, "to-upper-case"(t) {
    return { type: "string", value: y(t[0]).toUpperCase(), quoted: false };
  }, "to-lower-case"(t) {
    return { type: "string", value: y(t[0]).toLowerCase(), quoted: false };
  }, quote(t) {
    return { type: "string", value: y(t[0]), quoted: true };
  }, unquote(t) {
    return { type: "string", value: y(t[0]), quoted: false };
  }, length(t) {
    let e = t[0];
    return e.type === "list" ? { type: "number", value: e.values.length, unit: "" } : e.type === "map" ? { type: "number", value: e.entries.size, unit: "" } : { type: "number", value: 1, unit: "" };
  }, nth(t) {
    let e = t[0], i = Math.floor(m(t[1], 1));
    return e.type === "list" && (i < 0 && (i = e.values.length + i + 1), i >= 1 && i <= e.values.length) ? e.values[i - 1] : { type: "null" };
  }, join(t) {
    let e = t[0], i = t[1], s = t[2] ? y(t[2]) : ",", r = e.type === "list" ? e.values : [e], n = i.type === "list" ? i.values : [i];
    return { type: "list", values: [...r, ...n], separator: s === " " ? " " : "," };
  }, append(t) {
    let e = t[0], i = t[1], s = t[2] ? y(t[2]) : ",", r = e.type === "list" ? [...e.values] : [e];
    return r.push(i), { type: "list", values: r, separator: s === " " ? " " : "," };
  }, index(t) {
    let e = t[0], i = t[1];
    if (e.type !== "list") return { type: "null" };
    let s = E(i), r = e.values.findIndex((n) => E(n) === s);
    return { type: "number", value: r === -1 ? 0 : r + 1, unit: "" };
  }, "map-get"(t) {
    let e = t[0], i = y(t[1]);
    return e.type === "map" ? e.entries.get(i) || { type: "null" } : { type: "null" };
  }, "map-keys"(t) {
    let e = t[0];
    if (e.type === "map") {
      let i = [];
      return e.entries.forEach((s, r) => {
        i.push({ type: "string", value: r, quoted: false });
      }), { type: "list", values: i, separator: "," };
    }
    return { type: "list", values: [], separator: "," };
  }, "map-values"(t) {
    let e = t[0];
    if (e.type === "map") {
      let i = [];
      return e.entries.forEach((s) => {
        i.push(s);
      }), { type: "list", values: i, separator: "," };
    }
    return { type: "list", values: [], separator: "," };
  }, "map-has-key"(t) {
    let e = t[0], i = y(t[1]);
    return e.type === "map" ? { type: "boolean", value: e.entries.has(i) } : { type: "boolean", value: false };
  }, "type-of"(t) {
    return { type: "string", value: t[0].type, quoted: false };
  }, inspect(t) {
    return { type: "string", value: E(t[0]), quoted: true };
  }, if(t) {
    let e = t[0], i = t[1], s = t[2] || { type: "null" };
    return (e.type === "boolean" ? e.value : e.type !== "null") ? i : s;
  } };
  function w(t, e) {
    let i = null;
    for (let s = 0; s < t.length; s++) {
      let r = t[s];
      if (i) {
        r === i && t[s - 1] !== "\\" && (i = null);
        continue;
      }
      if (r === '"' || r === "'") {
        i = r;
        continue;
      }
      if (r === e) return s;
    }
    return -1;
  }
  function ot(t, e) {
    return w(t, e) !== -1;
  }
  var pt = { px: { px: 1, em: 1 / 16, rem: 1 / 16, pt: 0.75, pc: 9, in: 96, cm: 37.8, mm: 3.78 }, em: { px: 16, em: 1, rem: 1 }, rem: { px: 16, rem: 1, em: 1 }, pt: { px: 4 / 3, pt: 1 }, pc: { px: 1 / 9, pc: 1 }, in: { px: 1 / 96, in: 1, cm: 2.54, mm: 25.4 }, cm: { px: 1 / 37.8, cm: 1, mm: 10, in: 1 / 2.54 }, mm: { px: 1 / 3.78, mm: 1, cm: 0.1 }, "%": { "%": 1 }, deg: { deg: 1, rad: Math.PI / 180, turn: 1 / 360, grad: 0.9 }, rad: { rad: 1, deg: 180 / Math.PI, turn: 1 / (2 * Math.PI) }, turn: { turn: 1, deg: 360, rad: 2 * Math.PI }, s: { s: 1, ms: 1e3 }, ms: { ms: 1, s: 1e-3 } };
  function R(t = null) {
    return { variables: /* @__PURE__ */ new Map(), parent: t };
  }
  function Z(t, e) {
    let i = e.startsWith("$") ? e : `$${e}`, s = t;
    for (; s; ) {
      if (s.variables.has(i)) return s.variables.get(i);
      s = s.parent;
    }
  }
  function b(t, e, i) {
    let s = e.startsWith("$") ? e : `$${e}`, r = t;
    for (; r; ) {
      if (r.variables.has(s)) {
        r.variables.set(s, i);
        return;
      }
      r = r.parent;
    }
    t.variables.set(s, i);
  }
  function ct(t) {
    let e = 0, i = null;
    for (let s = 0; s < t.length; s++) {
      let r = t[s];
      if (i) {
        r === i && t[s - 1] !== "\\" && (i = null);
        continue;
      }
      if (r === '"' || r === "'") {
        i = r;
        continue;
      }
      if (r === "(" || r === "[" || r === "{") {
        e++;
        continue;
      }
      if (r === ")" || r === "]" || r === "}") {
        e--;
        continue;
      }
      if (e === 0 && r === ",") return true;
    }
    return false;
  }
  function _(t) {
    let e = t.trim();
    if (e === "" || e === "null") return { type: "null" };
    if (e === "true") return { type: "boolean", value: true };
    if (e === "false") return { type: "boolean", value: false };
    let i = K(e);
    if (i) return i;
    let s = e.match(/^(-?\d*\.?\d+(?:e[+-]?\d+)?)([\w%]*)$/i);
    if (s) return { type: "number", value: parseFloat(s[1]), unit: s[2] || "" };
    if (e.startsWith('"') && e.endsWith('"') || e.startsWith("'") && e.endsWith("'")) return { type: "string", value: e.slice(1, -1), quoted: true };
    if (e.startsWith("(") && e.endsWith(")")) {
      let r = e.slice(1, -1).trim();
      return w(r, ":") > 0 ? P(e) : O(e);
    }
    return ct(e) ? O(e) : { type: "string", value: e, quoted: false };
  }
  function W(t) {
    switch (t.type) {
      case "null":
        return false;
      case "boolean":
        return t.value;
      case "string":
        return t.value !== "";
      case "number":
        return t.value !== 0;
      case "list":
        return t.values.length > 0;
      case "map":
        return t.entries.size > 0;
      case "color":
        return true;
    }
  }
  function ft(t, e, i) {
    if (i === "==" || i === "!=") {
      let s = V(t, e);
      return i === "==" ? s : !s;
    }
    if (t.type === "number" && e.type === "number") {
      let s = t.value, r = G(e.value, e.unit, t.unit) ?? e.value;
      switch (i) {
        case "<":
          return s < r;
        case ">":
          return s > r;
        case "<=":
          return s <= r;
        case ">=":
          return s >= r;
      }
    }
    if (t.type === "string" && e.type === "string") switch (i) {
      case "<":
        return t.value < e.value;
      case ">":
        return t.value > e.value;
      case "<=":
        return t.value <= e.value;
      case ">=":
        return t.value >= e.value;
    }
    return false;
  }
  function V(t, e) {
    if (t.type !== e.type) return false;
    switch (t.type) {
      case "number":
        return t.value === e.value && t.unit === e.unit;
      case "string":
        return t.value === e.value;
      case "boolean":
        return t.value === e.value;
      case "color":
        let i = e;
        return t.r === i.r && t.g === i.g && t.b === i.b && t.a === i.a;
      case "null":
        return true;
      case "list":
        let s = e;
        return t.values.length !== s.values.length ? false : t.values.every((n, a) => V(n, s.values[a]));
      case "map":
        let r = e;
        if (t.entries.size !== r.entries.size) return false;
        for (let [n, a] of t.entries) {
          let l = r.entries.get(n);
          if (!l || !V(a, l)) return false;
        }
        return true;
    }
  }
  function q(t) {
    return t.type === "string" ? t.value : E(t);
  }
  function Y(t, e, i) {
    if (i === "+" && (t.type === "string" || e.type === "string")) return { type: "string", value: q(t) + q(e), quoted: false };
    if (t.type === "number" && e.type === "number") {
      let s = e.value, r = t.unit || e.unit;
      if (t.unit && e.unit && t.unit !== e.unit) {
        let a = G(e.value, e.unit, t.unit);
        a !== null && (s = a), r = t.unit;
      }
      let n;
      switch (i) {
        case "+":
          n = t.value + s;
          break;
        case "-":
          n = t.value - s;
          break;
        case "*":
          n = t.value * s, t.unit && e.unit && (r = t.unit);
          break;
        case "/":
          if (s === 0) return { error: "DIVISION_BY_ZERO", message: "Division by zero" };
          n = t.value / s, t.unit === e.unit && (r = "");
          break;
        case "%":
          if (s === 0) return { error: "DIVISION_BY_ZERO", message: "Modulo by zero" };
          n = t.value % s;
          break;
        default:
          return { error: "TYPE_ERROR", message: `Unknown operator: ${i}` };
      }
      return { type: "number", value: n, unit: r };
    }
    return t.type === "color" && e.type === "number" && i === "*" ? { type: "color", r: Math.round(t.r * e.value), g: Math.round(t.g * e.value), b: Math.round(t.b * e.value), a: t.a } : { error: "TYPE_ERROR", message: `Cannot perform ${i} on ${t.type} and ${e.type}` };
  }
  function G(t, e, i) {
    if (e === i || !e || !i) return t;
    let s = pt[e];
    return s && s[i] !== void 0 ? t * s[i] : null;
  }
  function O(t) {
    let e = t.trim();
    if (e.startsWith("(") && e.endsWith(")")) {
      let i = e.slice(1, -1).trim();
      return z(i);
    }
    return z(e);
  }
  function z(t) {
    let e = t.includes(",") ? "," : " ";
    return { type: "list", values: T(t, e).map((i) => _(i.trim())), separator: e };
  }
  function P(t) {
    let e = t.trim();
    if (!e.startsWith("(") || !e.endsWith(")")) return { type: "map", entries: /* @__PURE__ */ new Map() };
    let i = e.slice(1, -1).trim(), s = /* @__PURE__ */ new Map(), r = T(i, ",");
    for (let n of r) {
      let a = w(n, ":");
      if (a === -1) continue;
      let l = n.slice(0, a).trim(), h = n.slice(a + 1).trim();
      s.set(l, _(h));
    }
    return { type: "map", entries: s };
  }
  function T(t, e) {
    let i = [], s = "", r = 0, n = null;
    for (let a = 0; a < t.length; a++) {
      let l = t[a];
      if (n) {
        s += l, l === n && t[a - 1] !== "\\" && (n = null);
        continue;
      }
      if (l === '"' || l === "'") {
        n = l, s += l;
        continue;
      }
      if (l === "(" || l === "[" || l === "{") {
        r++, s += l;
        continue;
      }
      if (l === ")" || l === "]" || l === "}") {
        r--, s += l;
        continue;
      }
      if (r === 0 && l === e[0]) {
        e === " " && s.trim() || e === "," ? (i.push(s), s = "") : s += l;
        continue;
      }
      s += l;
    }
    return s.trim() && i.push(s), i;
  }
  function dt(t) {
    function e(a, l, h) {
      let u = a.trim();
      if (!u) return { type: "null" };
      if (u.startsWith("$")) {
        let d = u.split(/[^$\w-]/)[0], g = Z(l, d);
        if (!g) return { type: "string", value: u, quoted: false };
        if (d === u) return g;
      }
      let c = u.match(/^([\w-]+)\s*\(/);
      if (c) {
        let d = c[1], g = d.length, x = mt(u, g);
        if (x !== -1) {
          if (/^(url|var|calc|clamp|attr|env|linear-gradient|radial-gradient|conic-gradient|repeating-linear-gradient|repeating-radial-gradient|color|hwb|lab|lch|oklab|oklch)$/i.test(d) && !(h != null && h.has(d)) && !F[d]) return { type: "string", value: u, quoted: false };
          let M = u.slice(g + 1, x), I = n(M, l, h);
          if (h != null && h.has(d)) {
            let $ = h.get(d)(...I);
            return typeof $ == "string" ? _($) : $;
          }
          if (F[d]) {
            let $ = F[d](I);
            return typeof $ == "string" ? _($) : $;
          }
          return { type: "string", value: u, quoted: false };
        }
      }
      let p = B(u, " or ");
      if (p.length > 1) {
        for (let d of p) {
          let g = e(d, l, h);
          if (W(g)) return { type: "boolean", value: true };
        }
        return { type: "boolean", value: false };
      }
      let o = B(u, " and ");
      if (o.length > 1) {
        for (let d of o) {
          let g = e(d, l, h);
          if (!W(g)) return { type: "boolean", value: false };
        }
        return { type: "boolean", value: true };
      }
      for (let d of ["==", "!=", ">=", "<=", ">", "<"]) {
        let g = B(u, d);
        if (g.length === 2) {
          let x = e(g[0], l, h), M = e(g[1], l, h);
          return { type: "boolean", value: ft(x, M, d) };
        }
      }
      if (u.startsWith("not ") || u.startsWith("not(")) {
        let d = (u.startsWith("not("), u.slice(4)), g = e(d, l, h);
        return { type: "boolean", value: !W(g) };
      }
      let f = i(u, l, h);
      if (f) return f;
      if (u.includes(" ") && u.includes("$")) {
        let d = T(u, " ");
        if (d.length > 1) return { type: "list", values: d.map((g) => e(g.trim(), l, h)), separator: " " };
      }
      return _(u);
    }
    function i(a, l, h) {
      let u = 0, c = null;
      for (let p = a.length - 1; p >= 0; p--) {
        let o = a[p];
        if (c) {
          o === c && a[p - 1] !== "\\" && (c = null);
          continue;
        }
        if (o === '"' || o === "'") {
          c = o;
          continue;
        }
        if (o === ")" || o === "]" || o === "}") {
          u++;
          continue;
        }
        if (o === "(" || o === "[" || o === "{") {
          u--;
          continue;
        }
        if (u === 0 && (o === "+" || o === "-")) {
          if (p === 0) continue;
          let f = a[p - 1];
          if (f === "e" || f === "E") continue;
          if (o === "-") {
            if (!/\s/.test(f) && !(f === ")" || f === "]" || f === "}")) continue;
            let x = a[p + 1];
            if (x && /[a-zA-Z]/.test(x)) continue;
          }
          let d = a.slice(0, p).trim(), g = a.slice(p + 1).trim();
          if (d && g) {
            let x = e(d, l, h), M = e(g, l, h), I = Y(x, M, o);
            return "error" in I ? (t({ type: "error", code: I.error, message: I.message }), { type: "null" }) : I;
          }
        }
      }
      return s(a, l, h);
    }
    function s(a, l, h) {
      let u = 0, c = null;
      for (let p = a.length - 1; p >= 0; p--) {
        let o = a[p];
        if (c) {
          o === c && a[p - 1] !== "\\" && (c = null);
          continue;
        }
        if (o === '"' || o === "'") {
          c = o;
          continue;
        }
        if (o === ")" || o === "]" || o === "}") {
          u++;
          continue;
        }
        if (o === "(" || o === "[" || o === "{") {
          u--;
          continue;
        }
        if (u === 0 && (o === "*" || o === "/" || o === "%")) {
          let f = a.slice(0, p).trim(), d = a.slice(p + 1).trim();
          if (f && d) {
            let g = e(f, l, h), x = e(d, l, h), M = Y(g, x, o);
            return "error" in M ? (t({ type: "error", code: M.error, message: M.message }), { type: "null" }) : M;
          }
        }
      }
      if (a.startsWith("(") && a.endsWith(")")) {
        let p = a.slice(1, -1).trim();
        return p ? ot(p, ",") || w(p, ":") > 0 ? _(a) : e(p, l, h) : { type: "list", values: [], separator: " " };
      }
      return null;
    }
    function r(a, l) {
      let h = e(a, l);
      return W(h);
    }
    function n(a, l, h) {
      let u = [], c = T(a, ",");
      for (let p of c) u.push(e(p.trim(), l, h));
      return u;
    }
    return { evaluate: e, evaluateCondition: r };
  }
  function mt(t, e) {
    let i = 0, s = null;
    for (let r = e; r < t.length; r++) {
      let n = t[r];
      if (s) {
        n === s && t[r - 1] !== "\\" && (s = null);
        continue;
      }
      if (n === '"' || n === "'") {
        s = n;
        continue;
      }
      if (n === "(") i++;
      else if (n === ")" && (i--, i === 0)) return r;
    }
    return -1;
  }
  function B(t, e) {
    let i = [], s = "", r = 0, n = null, a = 0;
    for (; a < t.length; ) {
      let l = t[a];
      if (n) {
        s += l, l === n && t[a - 1] !== "\\" && (n = null), a++;
        continue;
      }
      if (l === '"' || l === "'") {
        n = l, s += l, a++;
        continue;
      }
      if (l === "(" || l === "[" || l === "{") {
        r++, s += l, a++;
        continue;
      }
      if (l === ")" || l === "]" || l === "}") {
        r--, s += l, a++;
        continue;
      }
      if (r === 0 && t.slice(a, a + e.length) === e) {
        i.push(s), s = "", a += e.length;
        continue;
      }
      s += l, a++;
    }
    return s && i.push(s), i;
  }
  var gt = { maxIterations: 1e4, maxOutputRules: 5e4, maxNestingDepth: 64, maxInputSize: 1024 * 1024, timeout: 5e3, strictMode: false, minify: false, preserveBangComments: true };
  var kt = class {
    constructor(t = {}) {
      this.input = "", this.pos = 0, this.valueStartPos = 0, this.evaluator = dt((e) => this.addError(e)), this.inMixinContext = false, this.inRulesetContext = false, this.config = { ...gt, ...t };
    }
    compile(t) {
      if (this.config.maxInputSize > 0 && t.length > this.config.maxInputSize) return { css: "", errors: [{ type: "error", code: "MAX_INPUT_SIZE", message: `Input exceeds maximum size of ${this.config.maxInputSize} bytes` }], warnings: [], stats: { iterations: 0, rules: 0, duration: 0, inputSize: t.length, outputSize: 0 } };
      this.input = t, this.pos = 0, this.state = { config: this.config, scope: R(), mixins: /* @__PURE__ */ new Map(), functions: /* @__PURE__ */ new Map(), iterations: 0, rules: 0, startTime: Date.now(), errors: [], warnings: [], output: [], selectorStack: [], atRuleStack: [] };
      try {
        this.parseStylesheet();
      } catch (i) {
        i instanceof A ? this.addError({ type: "error", code: i.code, message: i.message, start: i.location }) : this.addError({ type: "error", code: "SYNTAX_ERROR", message: String(i) });
      }
      let e = this.formatOutput();
      return { css: e, errors: this.state.errors, warnings: this.state.warnings, stats: { iterations: this.state.iterations, rules: this.state.rules, duration: Date.now() - this.state.startTime, inputSize: t.length, outputSize: e.length } };
    }
    checkLimits() {
      if (this.config.maxIterations > 0 && this.state.iterations >= this.config.maxIterations) throw new A("MAX_ITERATIONS", "Maximum iterations exceeded", this.location());
      if (this.config.timeout > 0 && Date.now() - this.state.startTime >= this.config.timeout) throw new A("TIMEOUT", "Compilation timeout", this.location());
      if (this.config.maxOutputRules > 0 && this.state.rules >= this.config.maxOutputRules) throw new A("MAX_OUTPUT_RULES", "Maximum output rules exceeded", this.location());
    }
    addError(t) {
      if (this.state.errors.push({ type: "error", ...t }), this.config.strictMode) throw new A(t.code, t.message, t.start);
    }
    addWarning(t) {
      this.state.warnings.push({ type: "warning", ...t });
    }
    location() {
      return this.locationAt(this.pos);
    }
    locationAt(t) {
      let e = 1, i = 0;
      for (let s = 0; s < t && s < this.input.length; s++) this.input[s] === `
` ? (e++, i = 0) : i++;
      return { line: e, column: i, offset: t };
    }
    peek(t = 0) {
      return this.input[this.pos + t] || "";
    }
    advance(t = 1) {
      let e = this.input.slice(this.pos, this.pos + t);
      return this.pos += t, e;
    }
    skipWhitespace() {
      for (; this.pos < this.input.length; ) {
        let t = this.peek();
        if (t === " " || t === "	" || t === `
` || t === "\r") this.advance();
        else if (t === "/" && this.peek(1) === "/") this.skipSingleLineComment();
        else {
          if (t === "/" && this.peek(1) === "*") break;
          break;
        }
      }
    }
    skipSingleLineComment() {
      for (; this.pos < this.input.length && this.peek() !== `
`; ) this.advance();
      this.peek() === `
` && this.advance();
    }
    readMultiLineComment() {
      let t = this.pos, e = this.peek(2) === "!";
      for (this.advance(2); this.pos < this.input.length; ) {
        if (this.peek() === "*" && this.peek(1) === "/") {
          this.advance(2);
          break;
        }
        this.advance();
      }
      let i = this.input.slice(t, this.pos);
      return e || !this.config.minify ? i : "";
    }
    readRawComment() {
      let t = this.pos;
      if (this.peek() === "/" && this.peek(1) === "*") {
        for (this.advance(2); this.pos < this.input.length && !(this.peek() === "*" && this.peek(1) === "/"); ) this.advance();
        this.pos < this.input.length && this.advance(2);
      } else for (this.advance(2); this.pos < this.input.length && this.peek() !== `
`; ) this.advance();
      return this.input.slice(t, this.pos);
    }
    parseStylesheet() {
      for (; this.pos < this.input.length && (this.checkLimits(), this.skipWhitespace(), !(this.pos >= this.input.length)); ) {
        let t = this.peek();
        if (t === "@") this.parseAtRule();
        else if (t === "$") this.parseVariableDeclaration();
        else if (t === "/" && this.peek(1) === "*") {
          let e = this.readMultiLineComment();
          e && this.state.output.push(e);
        } else {
          if (t === "}") break;
          t === ";" ? this.advance() : this.parseRuleset();
        }
      }
    }
    parseVariableDeclaration() {
      let t = this.readVariable();
      if (this.skipWhitespace(), this.peek() !== ":") {
        this.addError({ code: "SYNTAX_ERROR", message: `Expected ':' after variable name ${t}`, start: this.location() });
        return;
      }
      this.advance(), this.skipWhitespace();
      let e = this.readUntil(";", true).trim();
      this.peek() === ";" && this.advance();
      let i = this.evaluateExpression(e);
      b(this.state.scope, t, i);
    }
    readVariable() {
      let t = this.advance();
      for (; this.pos < this.input.length && this.isIdentChar(this.peek()); ) t += this.advance();
      return t;
    }
    parseAtRule() {
      let t = this.readAtKeyword();
      switch (t) {
        case "@mixin":
          this.parseMixin();
          break;
        case "@function":
          this.parseFunction();
          break;
        case "@include":
          this.parseInclude();
          break;
        case "@if":
          this.parseIf();
          break;
        case "@for":
          this.parseFor();
          break;
        case "@each":
          this.parseEach();
          break;
        case "@return":
          break;
        case "@media":
        case "@supports":
        case "@keyframes":
        case "@font-face":
        case "@import":
        case "@charset":
        case "@namespace":
        case "@page":
        case "@layer":
        case "@container":
        case "@scope":
        case "@starting-style":
          this.parseNativeAtRule(t);
          break;
        default:
          this.parseNativeAtRule(t);
      }
    }
    readAtKeyword() {
      let t = this.advance();
      for (; this.pos < this.input.length && this.isIdentChar(this.peek()); ) t += this.advance();
      return t;
    }
    parseMixin() {
      this.skipWhitespace();
      let t = this.readIdent();
      this.skipWhitespace();
      let e = this.parseParamDefinitions();
      if (this.skipWhitespace(), this.peek() !== "{") {
        this.addError({ code: "SYNTAX_ERROR", message: "Expected '{' after mixin definition", start: this.location() });
        return;
      }
      let i = this.readBlock();
      this.state.mixins.set(t, { name: t, params: e, body: i, start: this.location() });
    }
    parseFunction() {
      this.skipWhitespace();
      let t = this.readIdent();
      this.skipWhitespace();
      let e = this.parseParamDefinitions();
      if (this.skipWhitespace(), this.peek() !== "{") {
        this.addError({ code: "SYNTAX_ERROR", message: "Expected '{' after function definition", start: this.location() });
        return;
      }
      let i = this.readBlock();
      this.state.functions.set(t, { name: t, params: e, body: i, start: this.location() });
    }
    parseParamDefinitions() {
      let t = [];
      if (this.peek() !== "(") return t;
      for (this.advance(); this.pos < this.input.length && this.peek() !== ")" && (this.skipWhitespace(), this.peek() !== ")"); ) {
        if (this.peek() !== "$") {
          this.advance();
          continue;
        }
        let e = this.readVariable();
        this.skipWhitespace();
        let i = false;
        this.peek() === "." && this.peek(1) === "." && this.peek(2) === "." && (i = true, this.advance(3), this.skipWhitespace());
        let s;
        this.peek() === ":" && (this.advance(), this.skipWhitespace(), s = this.readParamDefault()), t.push({ name: e, defaultValue: s, variadic: i }), this.skipWhitespace(), this.peek() === "," && this.advance();
      }
      return this.peek() === ")" && this.advance(), t;
    }
    readParamDefault() {
      let t = "", e = 0;
      for (; this.pos < this.input.length; ) {
        let i = this.peek();
        if (e === 0 && (i === "," || i === ")")) break;
        (i === "(" || i === "[" || i === "{") && e++, (i === ")" || i === "]" || i === "}") && e--, t += this.advance();
      }
      return t.trim();
    }
    parseInclude() {
      this.skipWhitespace();
      let t = this.readIdent();
      this.skipWhitespace();
      let e = [], i = /* @__PURE__ */ new Map();
      if (this.peek() === "(") {
        for (this.advance(); this.pos < this.input.length && this.peek() !== ")" && (this.skipWhitespace(), this.peek() !== ")"); ) {
          let r = this.readArgument(), n = r.trim().match(/^(\$[\w-]+)\s*:\s*(.+)$/s);
          n ? i.set(n[1], n[2]) : e.push(r), this.skipWhitespace(), this.peek() === "," && this.advance();
        }
        this.peek() === ")" && this.advance();
      }
      this.skipWhitespace(), this.peek() === ";" && this.advance();
      let s = this.state.mixins.get(t);
      if (!s) {
        this.addError({ code: "UNDEFINED_MIXIN", message: `Undefined mixin: ${t}`, start: this.location() });
        return;
      }
      this.executeMixin(s, e, i);
    }
    executeMixin(t, e, i = /* @__PURE__ */ new Map()) {
      let s = R(this.state.scope), r = 0;
      for (let u = 0; u < t.params.length; u++) {
        let c = t.params[u];
        if (c.variadic) {
          let f = e.slice(r).map((d) => this.evaluateExpression(d));
          b(s, c.name, { type: "list", values: f, separator: "," });
          break;
        }
        if (i.has(c.name)) {
          let f = this.evaluateExpression(i.get(c.name));
          b(s, c.name, f);
          continue;
        }
        let p = e[r++] || c.defaultValue || "", o = this.evaluateExpression(p);
        b(s, c.name, o);
      }
      let n = this.state.scope, a = this.pos, l = this.input, h = this.inMixinContext;
      this.state.scope = s, this.input = t.body, this.pos = 0, this.inMixinContext = true, this.parseMixinBody(), this.state.scope = n, this.pos = a, this.input = l, this.inMixinContext = h;
    }
    parseMixinBody() {
      for (; this.pos < this.input.length && (this.checkLimits(), this.skipWhitespace(), !(this.pos >= this.input.length)); ) {
        let t = this.peek();
        if (t === "@") {
          let e = this.peekAtKeyword();
          e === "@include" ? (this.advance(8), this.parseInclude()) : e === "@if" ? (this.advance(3), this.parseIf()) : e === "@for" ? (this.advance(4), this.parseFor()) : e === "@each" ? (this.advance(5), this.parseEach()) : this.parseAtRule();
        } else if (t === "$") this.parseVariableDeclaration();
        else if (t === "/" && this.peek(1) === "*") {
          let e = this.readMultiLineComment();
          e && this.state.output.push(e);
        } else {
          if (t === "}") break;
          if (t === "&" || t === "." || t === "[" || t === "*" || t === "#" || t === ":" && this.looksLikeSelector()) this.parseRuleset();
          else {
            let e = this.parseDeclaration();
            e ? this.state.output.push(e) : this.peek() !== "}" && this.advance();
          }
        }
      }
    }
    parseIf() {
      this.skipWhitespace();
      let t = [], e = this.readUntil("{", false).trim(), i = this.readBlock();
      for (t.push({ condition: e, block: i }); this.skipWhitespace(), this.input.slice(this.pos, this.pos + 5) === "@else"; ) if (this.advance(5), this.skipWhitespace(), this.input.slice(this.pos, this.pos + 2) === "if") {
        this.advance(2), this.skipWhitespace();
        let s = this.readUntil("{", false).trim(), r = this.readBlock();
        t.push({ condition: s, block: r });
      } else if (this.peek() === "{") {
        let s = this.readBlock();
        t.push({ condition: null, block: s });
        break;
      } else break;
      for (let s of t) if (s.condition === null) {
        this.executeBlock(s.block);
        break;
      } else if (this.evaluateCondition(s.condition)) {
        this.executeBlock(s.block);
        break;
      }
    }
    parseFor() {
      if (this.skipWhitespace(), this.state.iterations++, this.checkLimits(), this.peek() !== "$") {
        this.addError({ code: "SYNTAX_ERROR", message: "Expected variable in @for", start: this.location() });
        return;
      }
      let t = this.readVariable();
      this.skipWhitespace();
      let e = this.readUntil("{", false).trim(), i = this.readBlock(), s = e.match(/from\s+(.+?)\s+(through|to)\s+(.+?)(?:\s+by\s+(.+))?$/i);
      if (!s) {
        this.addError({ code: "SYNTAX_ERROR", message: "Invalid @for syntax", start: this.location() });
        return;
      }
      let r = this.evaluateExpression(s[1]), n = this.evaluateExpression(s[3]), a = s[4] ? this.evaluateExpression(s[4]) : { type: "number", value: 1 }, l = s[2].toLowerCase() === "through";
      if (r.type !== "number" || n.type !== "number" || a.type !== "number") {
        this.addError({ code: "TYPE_ERROR", message: "@for requires numeric values", start: this.location() });
        return;
      }
      let h = r.value, u = n.value, c = Math.abs(a.value) || 1, p = u >= h ? 1 : -1, o = R(this.state.scope), f = this.state.scope, d = h;
      for (; p > 0 ? l ? d <= u : d < u : l ? d >= u : d > u; ) this.state.iterations++, this.checkLimits(), b(o, t, { type: "number", value: d, unit: "" }), this.state.scope = o, this.executeBlock(i), d += c * p;
      this.state.scope = f;
    }
    parseEach() {
      this.skipWhitespace(), this.state.iterations++, this.checkLimits();
      let t = [];
      for (; this.peek() === "$"; ) t.push(this.readVariable()), this.skipWhitespace(), this.peek() === "," && (this.advance(), this.skipWhitespace());
      let e = this.readUntil("{", false).trim(), i = this.readBlock(), s = e.match(/^in\s+(.+)$/i);
      if (!s) {
        this.addError({ code: "SYNTAX_ERROR", message: "Invalid @each syntax, expected 'in'", start: this.location() });
        return;
      }
      let r = s[1].trim(), n;
      r.startsWith("(") && w(r.slice(1), ":") > 0 ? n = P(r) : r.startsWith("$") ? n = this.evaluateExpression(r) : n = O(r);
      let a = R(this.state.scope), l = this.state.scope;
      if (n.type === "map") n.entries.forEach((h, u) => {
        this.state.iterations++, this.checkLimits(), t.length >= 1 && b(a, t[0], { type: "string", value: u, quoted: false }), t.length >= 2 && b(a, t[1], h), this.state.scope = a, this.executeBlock(i);
      });
      else if (n.type === "list") for (let h of n.values) {
        if (this.state.iterations++, this.checkLimits(), t.length === 1) b(a, t[0], h);
        else if (h.type === "list" && t.length > 1) for (let u = 0; u < t.length && u < h.values.length; u++) b(a, t[u], h.values[u]);
        this.state.scope = a, this.executeBlock(i);
      }
      else this.state.iterations++, this.checkLimits(), b(a, t[0], n), this.state.scope = a, this.executeBlock(i);
      this.state.scope = l;
    }
    parseNativeAtRule(t) {
      this.skipWhitespace();
      let e = this.readUntil("{;", false);
      if (this.skipWhitespace(), this.peek() === "{") {
        let i = this.interpolate(t), s = this.substituteVariables(this.interpolate(e.trim()));
        this.state.atRuleStack.push(`${i} ${s}`);
        let r = this.location();
        this.advance();
        let n = this.state.output;
        this.state.output = [], ["@font-face", "@page", "@counter-style", "@font-feature-values", "@property"].includes(t) ? this.parseDeclarationBlock() : this.parseStylesheet(), this.peek() === "}" ? this.advance() : this.addError({ code: "UNCLOSED_BLOCK", message: `Unclosed block: missing closing brace for "${i} ${s}"`, start: r, end: this.location() });
        let a = this.state.output.join(this.config.minify ? "" : `
`);
        this.state.output = n, a.trim() && this.state.output.push(`${i} ${s} {${this.config.minify ? "" : `
`}${a}${this.config.minify ? "" : `
`}}`), this.state.atRuleStack.pop();
      } else this.peek() === ";" && this.advance(), this.state.output.push(`${this.interpolate(t)} ${this.substituteVariables(this.interpolate(e.trim()))};`);
    }
    parseDeclarationBlock() {
      for (; this.pos < this.input.length && (this.skipWhitespace(), this.peek() !== "}"); ) {
        if (this.peek() === "/" && this.peek(1) === "*") {
          let e = this.readMultiLineComment();
          e && this.state.output.push(e);
          continue;
        }
        let t = this.parseDeclaration();
        t ? this.state.output.push("  " + t + ";") : this.peek() !== "}" && this.advance();
      }
    }
    parseRuleset() {
      let t = this.pos, e = this.readUntil("{", false);
      if (this.skipWhitespace(), this.peek() !== "{") {
        this.pos = t, this.readUntil(";}", true), this.peek() === ";" && this.advance();
        return;
      }
      let i = this.location();
      this.advance(), this.state.rules++, this.checkLimits();
      let s = this.parseSelectors(e), r = this.resolveSelectors(s);
      this.state.selectorStack.push(r.join(", "));
      let n = [], a = [], l = this.inRulesetContext;
      this.inRulesetContext = true;
      let h = false;
      for (; this.pos < this.input.length; ) {
        if (this.skipWhitespace(), this.peek() === "}") {
          this.advance(), h = true;
          break;
        }
        let u = this.peek();
        if (u === "/" && this.peek(1) === "*") {
          this.readMultiLineComment();
          continue;
        }
        if (u === "@") {
          let p = this.peekAtKeyword();
          if (p === "@include") {
            this.advance(8);
            let o = this.state.output;
            this.state.output = [], this.parseInclude();
            for (let f of this.state.output) f.includes("{") ? a.push(f) : n.push(f);
            this.state.output = o;
          } else if (p === "@if") {
            this.advance(3);
            let o = this.state.output;
            this.state.output = [], this.parseIf();
            for (let f of this.state.output) f.includes("{") ? a.push(f) : n.push(f);
            this.state.output = o;
          } else if (p === "@for") {
            this.advance(4);
            let o = this.state.output;
            this.state.output = [], this.parseFor();
            for (let f of this.state.output) f.includes("{") ? a.push(f) : n.push(f);
            this.state.output = o;
          } else if (p === "@each") {
            this.advance(5);
            let o = this.state.output;
            this.state.output = [], this.parseEach();
            for (let f of this.state.output) f.includes("{") ? a.push(f) : n.push(f);
            this.state.output = o;
          } else if (p === "@media" || p === "@supports" || p === "@container") {
            let o = this.state.output;
            this.state.output = [], this.parseAtRule(), a.push(...this.state.output), this.state.output = o;
          } else this.parseAtRule();
          continue;
        }
        if (u === "$") {
          this.parseVariableDeclaration();
          continue;
        }
        if (u === "&" || u === "." || u === "[" || u === ":" || u === "*" || u === "#" && this.peek(1) !== "{" || this.isIdentStart(u) && this.looksLikeSelector() || (u === "+" || u === ">" || u === "~") && this.looksLikeSelector()) {
          let p = this.state.output;
          this.state.output = [], this.parseRuleset(), a.push(...this.state.output), this.state.output = p;
          continue;
        }
        let c = this.parseDeclaration();
        c ? n.push(c) : this.peek() !== "}" && this.advance();
      }
      if (h || this.addError({ code: "UNCLOSED_BLOCK", message: `Unclosed block: missing closing brace for "${e.trim()}"`, start: i, end: this.location() }), this.inRulesetContext = l, this.state.selectorStack.pop(), n.length > 0) {
        let u = n.join(this.config.minify ? ";" : `;
  `), c = r.join(this.config.minify ? "," : ", ");
        this.config.minify ? this.state.output.push(`${c}{${u}}`) : this.state.output.push(`${c} {
  ${u};
}`);
      }
      this.state.output.push(...a);
    }
    peekAtKeyword() {
      let t = this.pos, e = "";
      for (; t < this.input.length && (this.input[t] === "@" || this.isIdentChar(this.input[t])); ) e += this.input[t], t++;
      return e;
    }
    looksLikeSelector() {
      let t = this.pos, e = 0;
      for (; t < this.input.length; ) {
        let i = this.input[t];
        if (i === "#" && this.input[t + 1] === "{") {
          let s = 1;
          for (t += 2; t < this.input.length && s > 0; ) this.input[t] === "{" && s++, this.input[t] === "}" && s--, t++;
          continue;
        }
        if (i === "{") return true;
        if (i === "}" && e === 0 || i === ";" && e === 0) return false;
        if (i === ":") {
          let s = this.input[t + 1];
          if ((s === ":" || s === " " || /[a-z]/i.test(s)) && /^:(hover|focus|active|visited|first-child|last-child|nth-child|before|after|not|where|is|has)/i.test(this.input.slice(t))) return true;
        }
        i === "(" && e++, i === ")" && e--, t++;
      }
      return false;
    }
    parseSelectors(t) {
      let e = [], i = "", s = 0;
      for (let r = 0; r < t.length; r++) {
        let n = t[r];
        (n === "(" || n === "[") && s++, (n === ")" || n === "]") && s--, n === "," && s === 0 ? (i.trim() && e.push(i.trim()), i = "") : i += n;
      }
      return i.trim() && e.push(i.trim()), e.map((r) => this.interpolate(r));
    }
    resolveSelectors(t) {
      if (this.state.selectorStack.length === 0) return t;
      let e = this.state.selectorStack[this.state.selectorStack.length - 1].split(/\s*,\s*/), i = [];
      for (let s of e) for (let r of t) r.includes("&") ? i.push(r.replace(/&/g, s)) : i.push(`${s} ${r}`);
      return i;
    }
    parseDeclaration() {
      let t = this.pos, e = "", i = false, s = 0;
      for (; this.pos < this.input.length; ) {
        let a = this.peek();
        if (a === "#" && this.peek(1) === "{") {
          i = true, s = 1, e += this.advance(2);
          continue;
        }
        if (i) {
          a === "{" && s++, a === "}" && (s--, s === 0 && (i = false)), e += this.advance();
          continue;
        }
        if (a === ":") break;
        if (a === ";" || a === "}" || a === "{") return this.pos = t, null;
        e += this.advance();
      }
      if (this.peek() !== ":") return null;
      this.advance(), this.skipWhitespace(), e = this.interpolate(e.trim()), this.valueStartPos = this.pos;
      let r = "", n = 0;
      for (i = false, s = 0; this.pos < this.input.length; ) {
        let a = this.peek();
        if (a === "#" && this.peek(1) === "{") {
          i = true, s = 1, r += this.advance(2);
          continue;
        }
        if (i) {
          a === "{" && s++, a === "}" && (s--, s === 0 && (i = false)), r += this.advance();
          continue;
        }
        if (a === "/" && this.peek(1) === "/") {
          let l = r.length > 0 ? r[r.length - 1] : "";
          if (l === "" || l === " " || l === "	" || l === `
` || l === "\r") {
            for (; this.pos < this.input.length && this.peek() !== `
`; ) this.advance();
            continue;
          }
        }
        if ((a === "(" || a === "[") && n++, (a === ")" || a === "]") && n--, (a === ";" || a === "}") && n === 0) {
          a === ";" && this.advance();
          break;
        }
        r += this.advance();
      }
      return r = this.processValue(r.trim()), `${e}: ${r}`;
    }
    processValue(t) {
      return t = this.interpolate(t), t = this.evaluateFunctionCalls(t), t = this.substituteVariables(t), t = this.evaluateMath(t), t;
    }
    evaluateFunctionCalls(t) {
      let e = /^(url|var|calc|min|max|clamp|attr|env|linear-gradient|radial-gradient|conic-gradient|repeating-linear-gradient|repeating-radial-gradient|color|hwb|lab|lch|oklab|oklch|rgb|rgba|hsl|hsla)$/i, i = /^(darken|lighten|saturate|desaturate|adjust-hue|rgba|mix|complement|invert|grayscale|red|green|blue|alpha|opacity|hue|saturation|lightness|round|ceil|floor|abs|min|max|percentage|length|nth|index|map-get|map-has-key|type-of|unit|unitless|quote|unquote|str-length|str-slice|str-index|to-upper-case|to-lower-case|if)$/i, s = t, r = true, n = 0, a = 100;
      for (; r && n < a; ) {
        r = false, n++;
        let l = /([a-zA-Z_][\w-]*)\s*\(([^()]*(?:\([^()]*\)[^()]*)*)\)/g;
        s = s.replace(l, (h, u, c, p) => {
          if (e.test(u) && !i.test(u)) return h;
          let o = this.state.functions.has(u);
          if (o || i.test(u)) try {
            let f = this.evaluateExpression(h);
            if (f.type !== "null") return r = true, E(f);
          } catch {
          }
          if (!i.test(u) && !o) {
            let f = this.evaluateFunctionCalls(c);
            if (f !== c) return r = true, `${u}(${f})`;
          }
          return h;
        });
      }
      return s;
    }
    interpolate(t) {
      let e = "", i = 0;
      for (; i < t.length; ) if (t[i] === "#" && t[i + 1] === "{") {
        let s = 1, r = i + 2;
        for (; r < t.length && s > 0; ) t[r] === "{" && s++, t[r] === "}" && s--, r++;
        let n = t.slice(i + 2, r - 1), a = this.evaluateExpression(n);
        a.type === "string" ? e += a.value : e += E(a), i = r;
      } else e += t[i], i++;
      return e;
    }
    substituteVariables(t) {
      return t.replace(/\$[\w-]+/g, (e, i) => {
        let s = Z(this.state.scope, e);
        if (s) return E(s);
        let r = this.valueStartPos + i;
        return this.addWarning({ code: "UNDEFINED_VARIABLE", message: `Undefined variable: ${e}`, start: this.locationAt(r), end: this.locationAt(r + e.length) }), e;
      });
    }
    evaluateMath(t) {
      if (this.looksLikeMath(t) && !t.includes("(")) {
        let e = this.evaluateExpression(t);
        return E(e);
      }
      return t.replace(/\(([^()]+)\)/g, (e, i, s) => {
        let r = t.slice(0, s);
        if (/(?:calc|var|min|max|clamp|url|rgb|rgba|hsl|hsla|hwb|lab|lch|oklab|oklch|color|linear-gradient|radial-gradient|conic-gradient|attr|translateX|translateY|translateZ|translate|translate3d|rotateX|rotateY|rotateZ|rotate|rotate3d|scaleX|scaleY|scaleZ|scale|scale3d|skewX|skewY|skew|perspective|matrix|matrix3d|cubic-bezier|steps|drop-shadow|blur|brightness|contrast|grayscale|hue-rotate|invert|opacity|saturate|sepia|path|polygon|circle|ellipse|inset|rect|image-set|element|paint|cross-fade|image|symbols|counter|counters|format|local|annotation|stylistic|ornaments|styleset|character-variant|swash|leader|target-counter|target-counters|target-text)\s*$/i.test(r)) return e;
        if (this.looksLikeMath(i)) {
          let n = this.evaluateExpression(i);
          return E(n);
        }
        return e;
      });
    }
    looksLikeMath(t) {
      if (/^(calc|var|min|max|clamp)\s*\(/i.test(t.trim())) return false;
      let e = /\$/.test(t);
      if (t.includes("/") && !e && !/\s\/\s/.test(t) && !/\s[+\-*%]\s/.test(t)) return false;
      let i = /\s[+\-*/%]\s/.test(t), s = e && /[+\-*/%]/.test(t);
      return (i || s) && (/\d/.test(t) || e);
    }
    evaluateExpression(t) {
      let e = this.interpolate(t), i = /* @__PURE__ */ new Map();
      return this.state.functions.forEach((s, r) => {
        i.set(r, (...n) => this.executeFunction(s, n));
      }), this.evaluator.evaluate(e, this.state.scope, i);
    }
    executeFunction(t, e) {
      let i = R(this.state.scope);
      for (let n = 0; n < t.params.length; n++) {
        let a = t.params[n], l = e[n] || (a.defaultValue ? this.evaluateExpression(a.defaultValue) : { type: "null" });
        b(i, a.name, l);
      }
      let s = this.state.scope;
      this.state.scope = i;
      let r = this.executeFunctionBody(t.body);
      return this.state.scope = s, r;
    }
    executeFunctionBody(t) {
      let e = this.pos, i = this.input;
      this.input = t, this.pos = 0;
      let s = { type: "null" };
      for (; this.pos < this.input.length && (this.skipWhitespace(), !(this.pos >= this.input.length)); ) if (this.peek() === "@") {
        let r = this.peekAtKeyword();
        if (r === "@return") {
          this.advance(7), this.skipWhitespace();
          let n = this.readUntil(";}", true).trim();
          this.peek() === ";" && this.advance(), s = this.evaluateExpression(n);
          break;
        } else if (r === "@if") {
          this.advance(3);
          let n = this.executeIfForReturn();
          if (n !== null) {
            s = n;
            break;
          }
        } else if (r === "@for") {
          this.advance(4);
          let n = this.executeForForReturn();
          if (n !== null) {
            s = n;
            break;
          }
        } else if (r === "@each") {
          this.advance(5);
          let n = this.executeEachForReturn();
          if (n !== null) {
            s = n;
            break;
          }
        } else this.readUntil(";}", true), this.peek() === ";" && this.advance();
      } else this.peek() === "$" ? this.parseVariableDeclaration() : (this.readUntil(";}", true), this.peek() === ";" && this.advance());
      return this.pos = e, this.input = i, s;
    }
    executeIfForReturn() {
      this.skipWhitespace();
      let t = [], e = this.readUntil("{", false).trim(), i = this.readBlock();
      for (t.push({ condition: e, block: i }); this.skipWhitespace(), this.input.slice(this.pos, this.pos + 5) === "@else"; ) if (this.advance(5), this.skipWhitespace(), this.input.slice(this.pos, this.pos + 2) === "if") {
        this.advance(2), this.skipWhitespace();
        let s = this.readUntil("{", false).trim(), r = this.readBlock();
        t.push({ condition: s, block: r });
      } else if (this.peek() === "{") {
        let s = this.readBlock();
        t.push({ condition: null, block: s });
        break;
      } else break;
      for (let s of t) if (s.condition === null) {
        let r = this.executeFunctionBody(s.block);
        if (r.type !== "null") return r;
        break;
      } else if (this.evaluateCondition(s.condition)) {
        let r = this.executeFunctionBody(s.block);
        if (r.type !== "null") return r;
        break;
      }
      return null;
    }
    executeForForReturn() {
      if (this.skipWhitespace(), this.state.iterations++, this.checkLimits(), this.peek() !== "$") return null;
      let t = this.readVariable();
      this.skipWhitespace();
      let e = this.readUntil("{", false).trim(), i = this.readBlock(), s = e.match(/from\s+(.+?)\s+(through|to)\s+(.+?)(?:\s+by\s+(.+))?$/i);
      if (!s) return null;
      let r = this.evaluateExpression(s[1]), n = this.evaluateExpression(s[3]), a = s[4] ? this.evaluateExpression(s[4]) : { type: "number", value: 1 }, l = s[2].toLowerCase() === "through";
      if (r.type !== "number" || n.type !== "number" || a.type !== "number") return null;
      let h = r.value, u = n.value, c = Math.abs(a.value) || 1, p = u >= h ? 1 : -1, o = R(this.state.scope), f = this.state.scope, d = h;
      for (; p > 0 ? l ? d <= u : d < u : l ? d >= u : d > u; ) {
        this.state.iterations++, this.checkLimits(), b(o, t, { type: "number", value: d, unit: "" }), this.state.scope = o;
        let g = this.executeFunctionBody(i);
        if (g.type !== "null") return this.state.scope = f, g;
        d += c * p;
      }
      return this.state.scope = f, null;
    }
    executeEachForReturn() {
      this.skipWhitespace(), this.state.iterations++, this.checkLimits();
      let t = [];
      for (; this.peek() === "$"; ) t.push(this.readVariable()), this.skipWhitespace(), this.peek() === "," && (this.advance(), this.skipWhitespace());
      let e = this.readUntil("{", false).trim(), i = this.readBlock(), s = e.match(/^in\s+(.+)$/i);
      if (!s) return null;
      let r = s[1].trim(), n;
      r.startsWith("(") && w(r.slice(1), ":") > 0 ? n = P(r) : r.startsWith("$") ? n = this.evaluateExpression(r) : n = O(r);
      let a = R(this.state.scope), l = this.state.scope;
      if (n.type === "map") for (let [h, u] of n.entries) {
        this.state.iterations++, this.checkLimits(), t.length >= 1 && b(a, t[0], { type: "string", value: h, quoted: false }), t.length >= 2 && b(a, t[1], u), this.state.scope = a;
        let c = this.executeFunctionBody(i);
        if (c.type !== "null") return this.state.scope = l, c;
      }
      else if (n.type === "list") for (let h of n.values) {
        this.state.iterations++, this.checkLimits(), t.length === 1 && b(a, t[0], h), this.state.scope = a;
        let u = this.executeFunctionBody(i);
        if (u.type !== "null") return this.state.scope = l, u;
      }
      return this.state.scope = l, null;
    }
    evaluateCondition(t) {
      let e = this.evaluateExpression(t);
      return W(e);
    }
    executeBlock(t) {
      let e = this.pos, i = this.input;
      this.input = t, this.pos = 0, this.inMixinContext || this.inRulesetContext ? this.parseMixinBody() : this.parseStylesheet(), this.pos = e, this.input = i;
    }
    readBlock() {
      if (this.peek() !== "{") return "";
      let t = this.location();
      this.advance();
      let e = 1, i = "", s = null;
      for (; this.pos < this.input.length && e > 0; ) {
        let r = this.peek();
        if (s) {
          i += this.advance(), r === s && this.input[this.pos - 2] !== "\\" && (s = null);
          continue;
        }
        if (r === "/" && this.peek(1) === "*") {
          i += this.readRawComment();
          continue;
        }
        if (r === "/" && this.peek(1) === "/") {
          let n = i.length > 0 ? i[i.length - 1] : "";
          if (n === "" || n === " " || n === "	" || n === `
` || n === "\r") {
            i += this.readRawComment();
            continue;
          }
        }
        if (r === '"' || r === "'") {
          s = r, i += this.advance();
          continue;
        }
        if (r === "{" && e++, r === "}" && (e--, e === 0)) {
          this.advance();
          break;
        }
        i += this.advance();
      }
      return e > 0 && this.addError({ code: "UNCLOSED_BLOCK", message: "Unclosed block: missing closing brace", start: t, end: this.location() }), i;
    }
    readUntil(t, e) {
      let i = "", s = 0, r = null;
      for (; this.pos < this.input.length; ) {
        let n = this.peek();
        if (r) {
          i += this.advance(), n === r && this.input[this.pos - 2] !== "\\" && (r = null);
          continue;
        }
        if (n === '"' || n === "'") {
          r = n, i += this.advance();
          continue;
        }
        if (n === "#" && this.peek(1) === "{") {
          i += this.advance(2);
          let a = 1;
          for (; this.pos < this.input.length && a > 0; ) {
            let l = this.peek();
            l === "{" && a++, l === "}" && a--, i += this.advance();
          }
          continue;
        }
        if (n === "/" && this.peek(1) === "*") {
          i += this.readRawComment();
          continue;
        }
        if (n === "/" && this.peek(1) === "/") {
          let a = i.length > 0 ? i[i.length - 1] : "";
          if (a === "" || a === " " || a === "	" || a === `
` || a === "\r") {
            for (; this.pos < this.input.length && this.peek() !== `
`; ) this.advance();
            continue;
          }
        }
        if (e && ((n === "(" || n === "[" || n === "{") && s++, (n === ")" || n === "]" || n === "}") && s--), s === 0 && t.includes(n)) break;
        i += this.advance();
      }
      return i;
    }
    readIdent() {
      let t = "";
      for (; this.pos < this.input.length && this.isIdentChar(this.peek()); ) t += this.advance();
      return t;
    }
    readArgument() {
      let t = "", e = 0, i = null;
      for (; this.pos < this.input.length; ) {
        let s = this.peek();
        if (i) {
          t += this.advance(), s === i && this.input[this.pos - 2] !== "\\" && (i = null);
          continue;
        }
        if (s === '"' || s === "'") {
          i = s, t += this.advance();
          continue;
        }
        if (s === "(" && e++, s === ")") {
          if (e === 0) break;
          e--;
        }
        if (s === "," && e === 0) break;
        t += this.advance();
      }
      return t.trim();
    }
    isIdentStart(t) {
      return t >= "a" && t <= "z" || t >= "A" && t <= "Z" || t === "_" || t === "-";
    }
    isIdentChar(t) {
      return this.isIdentStart(t) || t >= "0" && t <= "9";
    }
    formatOutput() {
      return this.config.minify ? this.state.output.join("") : this.state.output.join(`

`);
    }
  };
  var A = class extends Error {
    constructor(t, e, i) {
      super(e), this.code = t, this.location = i, this.name = "CompilerError";
    }
  };
  function vt(t, e) {
    return new kt(e).compile(t);
  }
  var bt = 3e3;
  var yt = 1e4;
  var Et = 5e3;
  function xt(t, e = {}) {
    const {
      timeout: i = bt,
      maxIterations: s = yt,
      hardTimeout: r = Et
    } = e;
    try {
      const n = performance.now(), a = vt(t, { timeout: i, maxIterations: s }), l = performance.now() - n;
      return l > r ? {
        css: t,
        errors: [
          {
            type: "error",
            code: 0,
            message: `Compilation timeout: took ${l.toFixed(0)}ms (limit: ${r}ms)`
          }
        ],
        timedOut: true
      } : a.errors.length > 0 ? {
        css: t,
        errors: a.errors,
        timedOut: false
      } : {
        css: a.css,
        errors: [],
        timedOut: false
      };
    } catch (n) {
      const a = n instanceof Error ? n.message : String(n);
      return {
        css: t,
        errors: [{ type: "error", code: 0, message: a }],
        timedOut: false
      };
    }
  }

  // node_modules/@braccato/core/dist/styles/variables.css
  var variables_default = ':root {\n  /* Optional image paint; themes own the asset and any HDR brightness policy. */\n  --blyrics-highlight-image: none;\n  --blyrics-image-glow-opacity-from: 0.5;\n  --blyrics-image-glow-opacity-to: 0;\n\n	/* Colors */\n	--blyrics-ui-text-color: var(\n		--blyrics-text-color,\n		color(display-p3 1 1 1 / 1)\n	);\n	--blyrics-glow-color: var(\n		--blyrics-highlight-color,\n		color(display-p3 1 1 1 / 0.5)\n	);\n	--blyrics-error-color: color(display-p3 0.992 0.882 0.882);\n	--blyrics-footer-bg-color: hsla(0, 0%, 100%, 0.1);\n	--blyrics-footer-border-color: hsla(0, 0%, 100%, 0.1);\n	--blyrics-footer-text-color: #aaa;\n	--blyrics-footer-link-color: #fff;\n	--blyrics-discord-hover-color: #5865f2;\n	--blyrics-vote-hover-color: hsla(0, 0%, 100%, 0.2);\n	--blyrics-lyric-active-color: var(\n		--blyrics-text-color,\n		color(display-p3 1 1 1 / var(--blyrics-active-opacity, 1))\n	);\n	--blyrics-lyric-inactive-color: color(\n		from var(--blyrics-text-color, color(display-p3 1 1 1)) display-p3 r g b /\n			var(--blyrics-inactive-opacity, 0.3)\n	);\n\n	--blyrics-richsync-timing-offset: 0.150s;\n	--blyrics-timing-offset: 0.115s;\n\n	--blyrics-scroll-timing-offset: 0.5s;\n\n	/* Typography */\n	/* The stack behind --noto-sans-universal is 32 Noto families and the extension is what loads\n	   them, so the declaration stays in misc.css, where two published themes select on it by name.\n	   Inside the extension the fallback is unreachable. It is one real family rather than a generic\n	   so that a standalone consumer without it still falls through to the rest of this stack; the\n	   CJK, Devanagari, Arabic, Hebrew and Thai coverage is what such a consumer gives up either\n	   way. */\n	--blyrics-default-font-family:\n		Satoshi, var(--noto-sans-universal, "Noto Sans"), Avenir, -apple-system,\n		BlinkMacSystemFont, Segoe UI, Roboto, Oxygen, Ubuntu, Cantarell, Open Sans,\n		Helvetica Neue, sans-serif;\n	--blyrics-font-size: 3rem;\n	--blyrics-font-weight: 700;\n	--blyrics-line-height: 1.333;\n\n	--blyrics-translated-font-size: 2rem;\n	--blyrics-translated-font-weight: 600;\n	--blyrics-translated-color: color(\n		display-p3 1 1 1 / var(--blyrics-translated-opacity, 0.6)\n	);\n\n	--blyrics-credits-label: "Written by";\n	--blyrics-credits-font-size: max(0.4em, 12px);\n	--blyrics-credits-opacity: 0.2;\n	--blyrics-credits-focused-opacity: 0.85;\n\n	--blyrics-footer-font-family: Satoshi, Roboto, Noto Naskh Arabic UI, Arial, sans-serif;\n	--blyrics-footer-font-size: 14px;\n	--blyrics-footer-font-weight: 400;\n\n	/* Animations */\n	--blyrics-animate-line-scale: 1;\n	--blyrics-animate-word-wobble: 1;\n	--blyrics-animate-highlight-swipe: 1;\n	--blyrics-animate-highlight-glow: 1;\n	--blyrics-animate-highlight-fade: 1;\n	--blyrics-animate-scroll: 1;\n	--blyrics-animate-instrumental: 1;\n	--blyrics-animate-decoration-entry: 1;\n\n	--blyrics-loader-transition-duration: 0.6s;\n	--blyrics-loader-transition-easing: cubic-bezier(0.22, 1, 0.36, 1);\n	--blyrics-scale-transition-duration: var(\n		--blyrics-transition-duration,\n		0.166s\n	);\n	--blyrics-line-enter-transform-from: scale(var(--blyrics-scale));\n	--blyrics-line-enter-transform-to: scale(var(--blyrics-active-scale));\n	--blyrics-line-exit-transform-from: scale(var(--blyrics-active-scale));\n	--blyrics-line-exit-transform-to: scale(var(--blyrics-scale));\n	--blyrics-line-enter-easing: ease;\n	--blyrics-line-exit-easing: ease;\n\n	--blyrics-lyric-highlight-fade-in-duration: var(\n		--blyrics-opacity-transition,\n		0.33s\n	);\n	--blyrics-lyric-highlight-fade-out-duration: var(\n		--blyrics-opacity-transition,\n		0.5s\n	);\n	--blyrics-lyric-highlight-fade-in-easing: ease;\n	--blyrics-lyric-highlight-fade-out-easing: ease;\n	--blyrics-highlight-swipe-easing: linear;\n	--blyrics-highlight-swipe-start-from: -0.2;\n	--blyrics-highlight-swipe-end-from: -0.1;\n	--blyrics-highlight-swipe-start-to: 1.4;\n	--blyrics-highlight-swipe-end-to: 1.5;\n	--blyrics-highlight-glow-radius-from: 0.8rem;\n	--blyrics-highlight-glow-radius-to: 0;\n	--blyrics-highlight-glow-duration-ratio: 1.2;\n	--blyrics-highlight-glow-min-duration: 1.2s;\n	--blyrics-highlight-glow-easing: ease;\n\n	--blyrics-wobble-duration: 1s;\n	--blyrics-word-wobble-transform-from: scaleX(1);\n	--blyrics-word-wobble-transform-peak: translateX(0.05em) scaleX(1.025);\n	--blyrics-word-wobble-transform-settle: translateX(0) scaleX(1);\n	--blyrics-word-wobble-transform-to: scaleX(1);\n	--blyrics-word-wobble-peak-offset: 0.125;\n	--blyrics-word-wobble-settle-offset: 0.75;\n	--blyrics-word-wobble-easing: ease;\n	--blyrics-word-wobble-peak-easing: ease-in-out;\n	--blyrics-word-wobble-end-easing: ease-out;\n\n	--blyrics-letter-wave-transform: translateY(-0.05em);\n	--blyrics-letter-wave-settle: translateY(-0.02em);\n	--blyrics-letter-wave-emphasis-scale: 1.11;\n	--blyrics-letter-wave-duration: 0.9s;\n	--blyrics-letter-wave-rise-easing: ease-in-out;\n	--blyrics-letter-wave-fall-easing: ease-out;\n\n	--blyrics-instrumental-fill-fade-duration: 150ms;\n	--blyrics-instrumental-fill-fade-easing: ease;\n	--blyrics-instrumental-fill-transform-from: translateY(78%);\n	--blyrics-instrumental-fill-transform-to: translateY(-4%);\n	--blyrics-instrumental-fill-easing: linear;\n	--blyrics-instrumental-wave-transform-from: scaleY(1.2);\n	--blyrics-instrumental-wave-transform-to: scaleY(0.0001);\n	--blyrics-instrumental-wave-easing: ease-in;\n	--blyrics-instrumental-wave-path-high: path("M -4 3 Q 1 2 5 3 Q 10 4 14 3 Q 18 2 22 3 Q 26 4 30 3 L 30 4 L -4 4 Z");\n	--blyrics-instrumental-wave-path-low: path("M -4 3 Q 1 4 5 3 Q 10 2 14 3 Q 18 4 22 3 Q 26 2 30 3 L 30 4 L -4 4 Z");\n	--blyrics-instrumental-wave-oscillation-duration: 1.25s;\n	--blyrics-instrumental-wave-oscillation-easing: ease-in-out;\n\n	/* Layout */\n	--blyrics-padding: 2rem;\n	--blyrics-margin: 2rem;\n	--blyrics-small-border-radius: 1rem;\n	--blyrics-border-radius: 1000rem;\n\n	/* Effects */\n	--blyrics-blur-amount: 30px;\n	--blyrics-scale: 0.95;\n	--blyrics-active-scale: 1;\n	--blyrics-error-opacity: 0.33;\n	--blyrics-background-blur: 100px;\n	--blyrics-background-saturate: 2;\n\n	/* Shared lyric scroll easing */\n	--blyrics-lyric-scroll-timing-function: var(\n		--blyrics-lyric-transition-timing-function,\n		cubic-bezier(0.86, 0, 0.2, 1)\n	);\n\n	/* Gradient stops */\n	--blyrics-gradient-stops:\n		transparent 0%, rgba(0, 0, 0, 0.013) 8.1%, rgba(0, 0, 0, 0.049) 15.5%,\n		rgba(0, 0, 0, 0.104) 22.5%, rgba(0, 0, 0, 0.175) 29%,\n		rgba(0, 0, 0, 0.259) 35.3%, rgba(0, 0, 0, 0.352) 41.2%,\n		rgba(0, 0, 0, 0.45) 47.1%, rgba(0, 0, 0, 0.55) 52.9%,\n		rgba(0, 0, 0, 0.648) 58.8%, rgba(0, 0, 0, 0.741) 64.7%,\n		rgba(0, 0, 0, 0.825) 71%, rgba(0, 0, 0, 0.896) 77.5%,\n		rgba(0, 0, 0, 0.951) 84.5%, rgba(0, 0, 0, 0.987) 91.9%, #000 100%;\n\n	--blyrics-shimmer-gradient: linear-gradient(\n    	110deg,\n    	color-mix(in srgb, var(--blyrics-ui-text-color) 50%, transparent) 30%,\n    	var(--blyrics-ui-text-color) 50%,\n    	color-mix(in srgb, var(--blyrics-ui-text-color) 50%, transparent) 70%\n  	);\n}\n\n/* Reduced-motion disables the vestibular triggers (zoom-on-active line scale,\n   translateX word wobble, and instrumental fill/wave motion) and flattens the\n   active/inactive scale delta. Smooth scroll remains enabled, but the animation\n   engine suppresses side-specific line-scroll differential effects.\n   Everything else is left on by design:\n     - karaoke swipe + highlight glow: gradient mask / drop-shadow fills, not movement.\n     - highlight fade-in / fade-out: opacity transitions are not motion. */\n@media (prefers-reduced-motion: reduce) {\n	:root {\n		--blyrics-animate-line-scale: 0;\n		--blyrics-animate-word-wobble: 0;\n		--blyrics-animate-instrumental: 0;\n		--blyrics-animate-decoration-entry: 0;\n\n		--blyrics-scale: 1;\n		--blyrics-active-scale: 1;\n	}\n}\n';

  // node_modules/@braccato/core/dist/styles/lyrics.css
  var lyrics_default = `@import url("image-highlights.css");

/* Resolve the default stack at each language boundary. A root-level var() would freeze
   the host's language-specific fallback before the lyric/translation language is known.
   Theme overrides remain inherited through --blyrics-font-family. */
.blyrics--line,
.blyrics--translated,
.blyrics--romanized {
	--blyrics-default-font-family:
		Satoshi, var(--noto-sans-universal, "Noto Sans"), Avenir, -apple-system,
		BlinkMacSystemFont, Segoe UI, Roboto, Oxygen, Ubuntu, Cantarell, Open Sans,
		Helvetica Neue, sans-serif;
	font-family: var(--blyrics-font-family, var(--blyrics-default-font-family));
}

/* Main container styles */
.blyrics-container {
	font-family: var(--blyrics-font-family, var(--blyrics-default-font-family));
	font-size: var(--blyrics-font-size);
	font-weight: var(--blyrics-font-weight);
	isolation: isolate;
	line-height: var(--blyrics-line-height);
	padding-bottom: calc(var(--blyrics-padding-bottom));
	padding-top: 2rem;
	position: relative !important;
	will-change: transform;
	z-index: 1;
}

.blyrics-container > div {
	box-sizing: border-box;
	cursor: pointer;
	padding: var(--blyrics-padding) 0.25em !important;
	transform: scale(var(--blyrics-scale));
	transform-origin: left center;
}

.blyrics--active {
	cursor: default;
}

.blyrics--line {
	color: var(--blyrics-lyric-inactive-color);
	max-width: 100%;
	unicode-bidi: plaintext;
	white-space: normal;
	word-break: normal;
}

.blyrics-line-main {
	display: block;
	max-width: 100%;
	overflow-wrap: normal;
	position: relative;
	text-align: inherit;
	unicode-bidi: plaintext;
	white-space: normal;
}

.blyrics-background-line {
	display: block;
	margin-top: 0.1em;
	max-width: 100%;
	position: relative;
	text-align: inherit;
	unicode-bidi: plaintext;
	white-space: normal;
}

.blyrics-bidi-run {
	display: block;
	max-width: 100%;
	unicode-bidi: normal;
	white-space: inherit;
}

.blyrics-highlight-run {
	inset: 0 0 auto;
	pointer-events: none;
	position: absolute;
	user-select: none;
	width: auto;
	z-index: 1;
}

.blyrics-word-group {
	display: inline-block;
	max-width: 100%;
	unicode-bidi: normal;
	vertical-align: baseline;
	white-space: nowrap;
}

.blyrics-word-group-long {
	display: inline;
	overflow-wrap: anywhere;
	white-space: normal;
	word-break: break-word;
}

.blyrics--word {
	color: var(--blyrics-lyric-inactive-color);
	display: inline;
	position: relative;
	transform: translateY(0);
	unicode-bidi: normal;
	white-space: inherit;
}

.blyrics-word-group:not(.blyrics-word-group-long) .blyrics--word {
	display: inline-block;
}

.blyrics-bidi-sensitive .blyrics-word-group,
.blyrics-bidi-sensitive .blyrics-word-group-long {
	display: contents;
	max-width: none;
	overflow-wrap: normal;
	unicode-bidi: normal;
	white-space: normal;
	word-break: normal;
}

.blyrics-bidi-sensitive .blyrics--word,
.blyrics-bidi-sensitive .blyrics-word-group:not(.blyrics-word-group-long) .blyrics--word {
	display: inline;
	white-space: inherit;
}

.blyrics--word.blyrics-word-highlight {
	opacity: 0;
	pointer-events: none;
}

.blyrics--letter {
	display: inline-block;
}

/* Atomic letter boxes otherwise take their visual ordering from the surrounding
   paragraph. Isolate each word's own dir=auto while keeping it inline/wrappable. */
.blyrics--word.blyrics-word--lettered {
	unicode-bidi: isolate;
}

/* WebRender snaps 2D-translated glyphs to whole pixels; perspective rasterizes them in local space. */
.blyrics-container[data-browser-engine="gecko"] .blyrics--animating .blyrics-word--lettered {
	perspective: 100000px;
}

/* The compositor's sweep. A cell is a word that is its own inline-block box, or one letter of a word
   that flows inline. Its mask box is 3 + fade cells wide and starts a cell before the cell: opaque up
   to half a cell past the cell's end (SWEEP_REST in sweepPlans.ts), then a soft edge \`fade\` cells
   wide, where fade is the swipe's width from its last start stop to its last end stop, in cells. The
   engine slides the mask back to where the swipe begins and the text inside it the other way by the
   same distance, so the glyphs hold still while the edge crosses them. With nothing animating the
   mask rests with the cell lit. */
.blyrics--word.blyrics-word-highlight.blyrics-word-highlight--sweep {
	color: var(--blyrics-lyric-active-color);
	--blyrics-sweep-angle: 90deg;
	--blyrics-sweep-fade: calc(
		var(--blyrics-highlight-swipe-end-to, 1.5) - var(--blyrics-highlight-swipe-start-to, 1.4)
	);
}

.blyrics--word.blyrics-word-highlight.blyrics-word-highlight--sweep.blyrics-rtl,
.blyrics-sweep-window.blyrics-sweep-cell[dir="rtl"] {
	--blyrics-sweep-angle: 270deg;
}

.blyrics-word-highlight--sweep .blyrics--letter.blyrics-sweep-cell {
	--blyrics-sweep-fade: calc(
		(var(--blyrics-highlight-swipe-end-to, 1.5) - var(--blyrics-highlight-swipe-start-to, 1.4)) *
			var(--letters, 1)
	);
}

/* The mask boxes are laid out by direction, which a \`dir="auto"\` word does not hand down to its letters,
   so each cell takes the direction of the word the engine sweeps it for. */
.blyrics-sweep-cell {
	direction: ltr;
	/* The mask boxes add nothing to the row's scroll width; the margin keeps the glow's halo. */
	overflow: clip;
	overflow-clip-margin: 2rem;
	position: relative;
}

/* WebKit puts a clipped inline-block's baseline at its bottom edge; paint containment clips without that. */
.blyrics-container[data-browser-engine="webkit"] .blyrics-sweep-cell {
	contain: paint;
	overflow: visible;
}

.blyrics-word-highlight--sweep.blyrics-rtl .blyrics-sweep-cell,
.blyrics-sweep-window.blyrics-sweep-cell[dir="rtl"] {
	direction: rtl;
}

.blyrics-sweep-mask {
	--blyrics-sweep-widths: calc(3 + var(--blyrics-sweep-fade));
	box-sizing: content-box;
	display: block;
	margin-inline-start: -100%;
	width: calc(var(--blyrics-sweep-widths) * 100%);
	/* Room above and below for the halo, the letter wave and glyphs that reach past the line box. */
	padding-block: calc(0.5em + var(--blyrics-highlight-glow-radius-from, 0.8rem));
	margin-block: calc(-0.5em - var(--blyrics-highlight-glow-radius-from, 0.8rem));
	--blyrics-sweep-solid: calc(250% / var(--blyrics-sweep-widths));
	--blyrics-sweep-clear: calc((2.5 + var(--blyrics-sweep-fade)) * 100% / var(--blyrics-sweep-widths));
	-webkit-mask-image: linear-gradient(var(--blyrics-sweep-angle), #000 var(--blyrics-sweep-solid), #0000 var(--blyrics-sweep-clear));
	mask-image: linear-gradient(var(--blyrics-sweep-angle), #000 var(--blyrics-sweep-solid), #0000 var(--blyrics-sweep-clear));
	-webkit-mask-repeat: no-repeat;
	mask-repeat: no-repeat;
}

.blyrics-sweep-text {
	box-sizing: content-box;
	display: block;
	isolation: isolate;
	margin-inline-start: calc(100% / var(--blyrics-sweep-widths));
	position: relative;
	width: calc(100% / var(--blyrics-sweep-widths));
}

/* A word that flows inline keeps its text here only for layout; its sweep is drawn by cells placed over
   each box it breaks into, which show the word from copies of its line. */
.blyrics--word.blyrics-word-highlight.blyrics-word-highlight--context {
	color: transparent;
}

.blyrics-sweep-context {
	inset: 0;
	opacity: 0;
	pointer-events: none;
	position: absolute;
	user-select: none;
	z-index: 1;
}

.blyrics-sweep-window {
	--blyrics-sweep-angle: 90deg;
	position: absolute;
}

.blyrics-sweep-window .blyrics-sweep-mask,
.blyrics-sweep-window .blyrics-sweep-text {
	height: 100%;
}

.blyrics-sweep-clone {
	color: transparent;
	max-width: none;
	position: absolute;
	text-shadow: none;
}

.blyrics-sweep-clone .blyrics--word {
	color: transparent;
}

.blyrics-sweep-clone .blyrics--word.blyrics-sweep-target {
	color: var(--blyrics-lyric-active-color);
}

/* text-decoration skips inline-block letters and rides the wave, so draw on the word box instead, from its
   center (fixed against the text at any line-height), with layout-neutral padding so a tight box can hold it. */
[blyrics-alt-hover] .blyrics--word:hover {
	padding-block: 0.25em;
	margin-block: -0.25em;
	background-image: linear-gradient(currentColor, currentColor);
	background-position: 0 calc(50% + 0.54em);
	background-repeat: no-repeat;
	background-size: 100% 0.06em;
}

.blyrics--line > .blyrics-line-main > .blyrics-background-lyric,
.blyrics--line > .blyrics-background-line > .blyrics-background-lyric,
.blyrics--line > .blyrics-line-main > .blyrics-bidi-run > .blyrics-background-lyric,
.blyrics--line > .blyrics-background-line > .blyrics-bidi-run > .blyrics-background-lyric,
.blyrics-sweep-clone > .blyrics-background-lyric {
	font-size: 0.75em;
	font-weight: 500;
}

.blyrics--line > .blyrics-line-main > .blyrics-word-group.blyrics-background-lyric,
.blyrics--line > .blyrics-background-line > .blyrics-word-group.blyrics-background-lyric,
.blyrics--line > .blyrics-line-main > .blyrics-bidi-run > .blyrics-word-group.blyrics-background-lyric,
.blyrics--line > .blyrics-background-line > .blyrics-bidi-run > .blyrics-word-group.blyrics-background-lyric {
	color: color-mix(in srgb, var(--blyrics-lyric-inactive-color) 78%, transparent);
}

.blyrics--translated,
.blyrics--romanized {
	animation: blyrics-decoration-in calc(var(--blyrics-animate-decoration-entry) * 0.35s)
		cubic-bezier(0.25, 1, 0.5, 1) both;
	color: var(--blyrics-translated-color);
	display: block;
	font-family: var(--blyrics-translated-font-family, var(--blyrics-font-family, var(--blyrics-default-font-family)));
	font-size: var(--blyrics-translated-font-size);
	font-weight: var(--blyrics-translated-font-weight);
	line-height: normal;
	margin-top: 8px;
	max-width: 100%;
	text-align: inherit;
	unicode-bidi: plaintext;
	white-space: normal;
}

@keyframes blyrics-decoration-in {
	from {
		opacity: 0;
		transform: translateY(-0.4em);
	}
}

.blyrics-container > .blyrics-credits {
	box-sizing: border-box;
	cursor: default;
	margin: 0;
	padding: var(--blyrics-padding) 0.25em;
	transform: scale(var(--blyrics-scale));
	transform-origin: left center;
}

.blyrics-credits {
	color: var(--blyrics-ui-text-color);
	opacity: var(--blyrics-credits-opacity);
	transition: opacity 0.35s cubic-bezier(0.25, 1, 0.5, 1);
}

.blyrics-credits__text {
	display: block;
	font-size: var(--blyrics-credits-font-size);
}

.blyrics-credits__text::before {
	content: var(--blyrics-credits-label) " ";
}

.blyrics-container[data-credits-focused] > .blyrics-credits,
.blyrics-container[data-sync="none"] > .blyrics-credits {
	opacity: var(--blyrics-credits-focused-opacity);
}

.blyrics--romanized {
	background: rgba(255, 255, 255, 0.05);
	border: 1px solid rgba(255, 255, 255, 0.1);
	border-radius: 1rem;
	box-sizing: border-box;
	display: block;
	font-size: calc(var(--blyrics-translated-font-size) / 1.25);
	padding: 0.25rem 0.75rem;
	width: fit-content;
}

.blyrics-rtl {
	direction: rtl;
}

.blyrics--line[data-direction="rtl"] {
	text-align: right;
	transform-origin: right center;
}

/* Secondary and tertiary vocals */
.blyrics--line[data-agent="v2"],
.blyrics--line[data-agent="v3"] {
	text-align: right;
	transform-origin: right center !important;
}

/* All vocals together */
.blyrics--line[data-agent="v1000"] {
	text-align: center;
	transform-origin: center center !important;
}

.blyrics--line[data-agent="v2"] .blyrics--romanized,
.blyrics--line[data-agent="v3"] .blyrics--romanized,
.blyrics--line[data-direction="rtl"] .blyrics--romanized {
	margin-left: auto;
}

.blyrics--line[data-agent="v1000"] .blyrics--romanized {
	margin-left: auto;
	margin-right: auto;
}

#blyrics-wrapper {
	margin-top: 0;
}
`;

  // node_modules/@braccato/core/dist/styles/image-highlights.css
  var image_highlights_default = "/* The renderer adds the instrumental image only for blyrics-image-highlights = true.\n   An SDR image is equally valid. HDR assets and dynamic-range-limit belong to the theme. */\n.blyrics-instrumental-image { display: none; }\n.blyrics--instrumental-icon[data-image-ready] .blyrics-instrumental-image { display: inline; }\n.blyrics--instrumental-icon[data-image-ready] .blyrics-instrumental-color { display: none; }\n@media (forced-colors: active) {\n  .blyrics--instrumental-icon[data-image-ready] .blyrics-instrumental-image { display: none; }\n  .blyrics--instrumental-icon[data-image-ready] .blyrics-instrumental-color { display: inline; }\n}\n";

  // node_modules/@braccato/core/dist/styles/instrumental.css
  var instrumental_default = `/* Instrumental break styles */
.blyrics--instrumental-icon {
	height: var(--blyrics-font-size);
	width: calc(var(--blyrics-font-size) + var(--blyrics-font-size) / 3);
	overflow: visible;
	margin-left: calc(var(--blyrics-font-size) / -3);
}

.blyrics-rtl.blyrics--instrumental .blyrics--instrumental-icon {
	margin-left: 0;
	margin-right: calc(var(--blyrics-font-size) / -3);
}

.blyrics--instrumental[data-agent="v2"] .blyrics--instrumental-icon,
.blyrics--instrumental[data-agent="v3"] .blyrics--instrumental-icon {
	margin-left: 0px;
	margin-right: calc(var(--blyrics-font-size) / -3);
}

.blyrics--instrumental[data-agent="v1000"] .blyrics--instrumental-icon {
	margin-left: 0;
	margin-right: 0;
}

.blyrics--instrumental-bg {
	fill: var(--blyrics-lyric-inactive-color);
}

.blyrics--instrumental-fill {
	fill: var(--blyrics-lyric-active-color);
	transition: opacity var(--blyrics-lyric-highlight-fade-out-duration, 0.5s) ease;
	opacity: 0;
}

.blyrics--instrumental.blyrics--animating .blyrics--instrumental-fill {
	transition: none;
	opacity: 1;
}

.blyrics--instrumental:not(.blyrics--pre-animating) .blyrics--wave-clip {
	transition-property: transform;
	transition-duration: 1000000s;
	transition-delay: 0s;
	transform: translateY(0%);
}

.blyrics--instrumental.blyrics--pre-animating:not(.blyrics--animating) .blyrics--wave-clip {
	animation: none;
	transform: translateY(78%);
}

.blyrics--instrumental.blyrics--animating .blyrics--wave-clip {
	transition-property: transform;
	transition-duration: calc(var(--blyrics-duration, 1ms) * 1);
	transition-timing-function: linear;
	transition-delay: var(--blyrics-anim-delay);
	transform: translateY(-4%);
}

.blyrics--wave-path {
	/* Set the transform origin to the bottom of the wave shape (y=4). */
	transform-box: fill-box;
	transform-origin: bottom;

	/* Prepare the WAAPI flatten transition. */
	transform: scaleY(1.2);

	d: var(--blyrics-instrumental-wave-path-high);
}

/* Gecko misplaces a fill-box origin inside a clipPath, so pin the wave's floor (y=4) in user units. */
.blyrics-container[data-browser-engine="gecko"] .blyrics--wave-path {
	transform-box: view-box;
	transform-origin: 0 4px;
}

/* Trigger the Flattening */
.blyrics--instrumental.blyrics--animating:not(.blyrics--paused) .blyrics--wave-path {
	/* Flatten the wave to 0 height */
	transform: scaleY(0);

	transition-property: transform;
	transition-duration: calc(var(--blyrics-duration, 1ms) * 1);
	transition-timing-function: ease-in;
	transition-delay: var(--blyrics-anim-delay);
}

/* If paused, we freeze the flattening where it is */
.blyrics--instrumental.blyrics--animating.blyrics--paused .blyrics--wave-path {
	transform: scaleY(0.0001); /* slightly different to force recalculation */
	transition-duration: 10000000000s;
	transition-property: transform;
	transition-timing-function: ease-out;
	transition-delay: 0s;
}
`;

  // stage.js
  var base = document.createElement("style");
  base.textContent = [variables_default, lyrics_default.replace(/@import[^;]+;/, ""), image_highlights_default, instrumental_default].join("\n");
  document.head.prepend(base);
  var post = (message) => window.webkit?.messageHandlers.stage.postMessage(message);
  var view = document.createElement("braccato-lyrics");
  view.host = { getScrollElement: () => document.getElementById("tab-renderer") };
  document.getElementById("blyrics-wrapper").append(view);
  view.addEventListener("braccato:line-click", (event) => post({ type: "seek", time: event.detail.timeS }));
  view.addEventListener("braccato:error", (event) => post({ type: "error", phase: event.detail.phase, message: String(event.detail.error) }));
  var clock = { time: 0, at: 0, isPlaying: false, rate: 1 };
  var songLines = [];
  var extras = {};
  var hang = () => {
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
  var frame = () => {
    const elapsed = clock.isPlaying ? Math.min((performance.now() - clock.at) / 1e3, 1) * clock.rate : 0;
    view.currentTime = clock.time + elapsed;
    if (clock.isPlaying) requestAnimationFrame(frame);
  };
  window.stage = {
    setTheme(source, isRics) {
      const result = isRics ? xt(source, { timeout: 3e3 }) : { css: source, errors: [] };
      view.theme = result.css;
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
          entry.addEventListener("click", (event) => {
            event.preventDefault();
            post({ type: "open", url });
          });
        }
        return entry;
      }));
    },
    setExtras(value) {
      extras = value;
      hang();
    },
    sync(time, isPlaying, rate) {
      const wasPlaying = clock.isPlaying;
      clock = { time, at: performance.now(), isPlaying, rate };
      view.playing = isPlaying;
      if (!isPlaying || !wasPlaying) frame();
    }
  };
  document.getElementById("tab-renderer").addEventListener("wheel", () => view.renderer?.noteUserScroll(), { passive: true });
  post({ type: "ready" });
})();
