// Runs inside music.youtube.com before the page's own scripts.
// The page keeps full control of streaming, ads, and Premium. This script reports what
// its player is doing and stops it from moving on to a queue of its own.
(() => {
  if (window.liquid || window.top !== window) return;

  const post = (message) => window.webkit.messageHandlers.player.postMessage(message);
  const player = () => document.getElementById("movie_player");
  const video = () => document.querySelector("#movie_player video");
  const isAd = () => player()?.classList.contains("ad-showing") ?? false;
  const loadedID = () => player()?.getVideoData?.()?.video_id ?? null;

  let wanted = new URLSearchParams(location.search).get("v");
  let volume = null;
  let rate = 1;
  let corrections = 0;
  let failureReported = false;
  let contentWasPlaying = false; // the last progress event came from the track, not an ad
  let isAtEnd = false; // the track was in its last moments when last heard
  let isAdAfterTrack = false;

  // Media keys and Control Center belong to the app's queue, not the page's.
  const session = navigator.mediaSession;
  if (session) {
    const metadata = Object.getOwnPropertyDescriptor(MediaSession.prototype, "metadata");
    const setHandler = session.setActionHandler.bind(session);
    session.setActionHandler = () => {};
    Object.defineProperty(session, "metadata", { configurable: true, get: () => null, set: () => {} });
    window.__setMetadata = (info) => metadata.set.call(session, new MediaMetadata(info));
    for (const action of ["play", "pause", "nexttrack", "previoustrack", "seekto"]) {
      try {
        setHandler(action, (detail) => post({ type: "command", action, time: detail.seekTime ?? null }));
      } catch {}
    }
  }

  const applyVolume = () => {
    const p = player();
    if (volume === null || !p?.setVolume) return;
    if (volume > 0) p.unMute?.();
    p.setVolume(volume);
  };

  // Ads always run at normal speed.
  const applyRate = () => {
    const p = player();
    if (!p?.setPlaybackRate || isAd() || p.getPlaybackRate() === rate) return;
    p.setPlaybackRate(rate);
  };

  // The page's layout leaves no room for the player at this size, so its Skip button would have no size
  // either. During an ad, or while the app shows the picture, the player gets the whole page.
  let showsVideo = false;
  const makeRoom = (ad) => {
    const root = document.documentElement;
    if (!root || !document.head || root.hasAttribute("liquid-ad") === (ad || showsVideo)) return;
    if (!document.getElementById("liquid-style")) {
      const style = document.createElement("style");
      style.id = "liquid-style";
      style.textContent = `[liquid-ad] :is(#player, #song-video, #movie_player) {
        display: block !important; visibility: visible !important; opacity: 1 !important;
        position: fixed !important; inset: 0 !important; margin: 0 !important; transform: none !important;
        width: 100vw !important; height: 100vh !important; max-width: none !important; max-height: none !important;
        z-index: 2147483000 !important;
      }
      [liquid-ad] #main-panel { z-index: 2147483000 !important; }
      [liquid-ad] #side-panel { visibility: hidden !important; }`;
      document.head.append(style);
    }
    root.toggleAttribute("liquid-ad", ad || showsVideo);
    window.dispatchEvent(new Event("resize"));
  };

  // Where YouTube's own Skip button is, once it offers one. The app shows that button to the
  // listener, since the player only takes a real click on it.
  const skipButton = () => {
    if (!isAd()) return null;
    for (const button of document.querySelectorAll(".ytp-skip-ad-button, .ytp-ad-skip-button-modern, .ytp-ad-skip-button")) {
      const { x, y, width, height } = button.getBoundingClientRect();
      if (width < 20 || height < 10 || getComputedStyle(button).visibility === "hidden") continue;
      // Something else may cover it.
      const top = document.elementFromPoint(x + width / 2, y + height / 2);
      if (top && button.contains(top)) return { x, y, width, height };
    }
    return null;
  };

  // A state of 1 means the player doesn't offer it for this track, and 0 means it can be changed now.
  const voiceBoost = () => {
    const p = player();
    const state = p?.getVoiceBoostState?.();
    if (state === undefined || state === 1) return null;
    return { isOn: p.getVoiceBoostUserPreference() === 2, isAvailable: state === 0 };
  };
  const captions = () => {
    const p = player();
    const tracks = p?.getPlayerResponse?.()?.captions?.playerCaptionsTracklistRenderer?.captionTracks;
    return tracks?.length && p.isSubtitlesOn ? { isOn: p.isSubtitlesOn(), isAvailable: true } : null;
  };
  let lastFeatures = "";
  const reportFeatures = () => {
    if (isAd() || !player()?.getAvailablePlaybackRates || loadedID() !== wanted) return;
    const features = {
      rates: player().getAvailablePlaybackRates(),
      voiceBoost: voiceBoost(),
      captions: captions(),
    };
    const text = JSON.stringify(features);
    if (text === lastFeatures) return;
    lastFeatures = text;
    post({ type: "features", ...features });
  };

  // When a track ends, the page starts whatever it had lined up. Put the wanted track back.
  const enforceTrack = () => {
    const id = loadedID();
    if (!id || isAd() || id === wanted) return true;
    if (wanted === null) {
      player().pauseVideo();
    } else if (corrections < 3) {
      corrections += 1;
      player().loadVideoById(wanted);
    }
    return false;
  };

  const finishTrack = () => {
    const finished = wanted;
    wanted = null;
    contentWasPlaying = isAtEnd = isAdAfterTrack = false;
    post({ type: "ended", videoID: finished });
  };

  const report = () => {
    const v = video();
    if (!v) return;
    // An ad can follow a track before the page says that the track ended.
    if (isAd()) {
      if (isAtEnd) isAdAfterTrack = true;
    } else if (isAdAfterTrack && wanted !== null) {
      finishTrack();
    }
    if (!enforceTrack()) return;
    const ad = isAd();
    makeRoom(ad);
    const status = player()?.getPlayerResponse?.()?.playabilityStatus;
    if (!ad && !failureReported && status && status.status !== "OK") {
      failureReported = true;
      post({ type: "failed", videoID: wanted, reason: status.reason ?? null });
      return;
    }
    post({
      type: "state", videoID: wanted, ad,
      time: v.currentTime, duration: Number.isFinite(v.duration) ? v.duration : null,
      paused: v.paused, buffering: !v.paused && v.readyState < 3,
      skip: ad ? skipButton() : null,
    });
  };

  document.addEventListener("ended", (event) => {
    if (event.target !== video() || !contentWasPlaying || wanted === null) return;
    finishTrack();
  }, true);

  let lastProgress = 0;
  document.addEventListener("timeupdate", (event) => {
    if (event.target !== video()) return;
    contentWasPlaying = !isAd() && loadedID() === wanted;
    if (contentWasPlaying) isAtEnd = video().duration - video().currentTime < 1.5;
    if (performance.now() - lastProgress < 200) return;
    lastProgress = performance.now();
    report();
  }, true);
  for (const name of ["play", "playing", "pause", "waiting", "seeked", "durationchange"]) {
    document.addEventListener(name, (event) => { if (event.target === video()) report(); }, true);
  }
  for (const name of ["loadedmetadata", "playing"]) {
    document.addEventListener(name, (event) => { if (event.target === video()) { applyVolume(); applyRate(); } }, true);
  }
  setInterval(() => { report(); applyRate(); reportFeatures(); }, 1000);

  window.liquid = {
    load(id) {
      const p = player();
      if (!p?.loadVideoById) return false;
      wanted = id;
      isAtEnd = isAdAfterTrack = false;
      corrections = 0;
      failureReported = false;
      contentWasPlaying = false;
      p.loadVideoById(id);
      return true;
    },
    stop() { wanted = null; player()?.pauseVideo?.(); },
    play() { player()?.playVideo?.(); },
    pause() { player()?.pauseVideo?.(); },
    seek(time) { if (!isAd()) player()?.seekTo?.(time, true); },
    setVolume(value) { volume = value; applyVolume(); },
    setRate(value) { rate = value; applyRate(); },
    setVoiceBoost(on) { player()?.setVoiceBoostUserPreference?.(on ? 2 : 1); reportFeatures(); },
    setCaptions(on) { if (player()?.isSubtitlesOn?.() !== on) player()?.toggleSubtitles?.(); reportFeatures(); },
    setShowsVideo(on) { showsVideo = on; makeRoom(isAd()); },
    // YouTube's "Stats for nerds", keeping only what reads as text.
    stats() {
      const all = player()?.getStatsForNerds?.() ?? {};
      return Object.fromEntries(Object.entries(all).filter(([name, value]) =>
        typeof value === "string" && value.trim() && !name.endsWith("style") && !name.endsWith("samples")));
    },
    debugText() { return player()?.getDebugText?.() ?? null; },
    setMetadata(info) { window.__setMetadata?.(info); },
  };
  post({ type: "ready" });
})();
