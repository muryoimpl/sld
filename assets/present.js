(function () {
  var slides = Array.prototype.slice.call(document.querySelectorAll(".slide"));
  if (slides.length === 0) return;
  var current = 0;
  var revealed = 0;
  var listeners = [];

  function fragments(i) {
    return Array.prototype.slice.call(slides[i].querySelectorAll(".fragment"));
  }
  function clamp(value, min, max) {
    return Math.max(min, Math.min(max, value));
  }
  function fit() {
    var scale = Math.min(window.innerWidth / 1280, window.innerHeight / 720);
    document.documentElement.style.setProperty("--scale", scale);
  }
  function go(i, count, source) {
    i = clamp(i, 0, slides.length - 1);
    count = clamp(count, 0, fragments(i).length);
    var changed = i !== current || count !== revealed;
    current = i;
    revealed = count;
    slides.forEach(function (s, n) { s.classList.toggle("active", n === i); });
    fragments(i).forEach(function (f, n) { f.classList.toggle("visible", n < count); });
    var hash = "#" + (i + 1);
    if (location.hash !== hash) history.replaceState(null, "", hash);
    if (changed || source === "init") {
      listeners.forEach(function (fn) { fn(source || "local"); });
    }
  }
  function next() {
    if (revealed < fragments(current).length) go(current, revealed + 1);
    else if (current < slides.length - 1) go(current + 1, 0);
  }
  function prev() {
    if (revealed > 0) go(current, revealed - 1);
    else if (current > 0) go(current - 1, fragments(current - 1).length);
  }
  function indexFromHash() {
    var n = parseInt(location.hash.replace("#", ""), 10);
    return isNaN(n) ? 0 : n - 1;
  }
  function toggleFullscreen() {
    if (document.fullscreenElement) document.exitFullscreen();
    else document.documentElement.requestFullscreen();
  }

  document.addEventListener("keydown", function (e) {
    if (e.altKey || e.ctrlKey || e.metaKey) return;
    switch (e.key) {
      case "ArrowRight": case "ArrowDown": case "PageDown": case " ": case "Enter":
        next(); break;
      case "ArrowLeft": case "ArrowUp": case "PageUp": case "Backspace":
        prev(); break;
      case "Home": go(0, 0); break;
      case "End": go(slides.length - 1, fragments(slides.length - 1).length); break;
      case "f": toggleFullscreen(); break;
      default: return;
    }
    e.preventDefault();
  });
  document.addEventListener("click", function (e) {
    if (e.button !== 0 || e.target.closest("a")) return;
    if (e.target.closest(".sld-presenter") && !e.target.closest(".sld-current")) return;
    next();
  });
  window.addEventListener("hashchange", function () {
    if (indexFromHash() !== current) go(indexFromHash(), 0);
  });
  window.addEventListener("resize", fit);

  window.sld = {
    slides: slides,
    fragments: fragments,
    current: function () { return current; },
    visibleCount: function () { return revealed; },
    go: go,
    onChange: function (fn) { listeners.push(fn); }
  };

  var restored = 0;
  try {
    restored = parseInt(sessionStorage.getItem("sld-fragments") || "0", 10) || 0;
    sessionStorage.removeItem("sld-fragments");
  } catch (e) {}
  fit();
  current = -1;
  go(indexFromHash(), restored);
})();
