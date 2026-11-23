(function () {
  var slides = Array.prototype.slice.call(document.querySelectorAll(".slide"));
  if (slides.length === 0) return;
  var current = 0;

  function fragments(i) {
    return Array.prototype.slice.call(slides[i].querySelectorAll(".fragment"));
  }
  function visibleCount(i) {
    return fragments(i).filter(function (f) { return f.classList.contains("visible"); }).length;
  }
  function fit() {
    var scale = Math.min(window.innerWidth / 1280, window.innerHeight / 720);
    document.documentElement.style.setProperty("--scale", scale);
  }
  function show(i, revealed) {
    i = Math.max(0, Math.min(slides.length - 1, i));
    slides.forEach(function (s, n) { s.classList.toggle("active", n === i); });
    fragments(i).forEach(function (f, n) { f.classList.toggle("visible", n < revealed); });
    current = i;
    var hash = "#" + (i + 1);
    if (location.hash !== hash) history.replaceState(null, "", hash);
  }
  function next() {
    var frags = fragments(current);
    var count = visibleCount(current);
    if (count < frags.length) { frags[count].classList.add("visible"); return; }
    if (current < slides.length - 1) show(current + 1, 0);
  }
  function prev() {
    var count = visibleCount(current);
    if (count > 0) { fragments(current)[count - 1].classList.remove("visible"); return; }
    if (current > 0) show(current - 1, fragments(current - 1).length);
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
      case "Home": show(0, 0); break;
      case "End": show(slides.length - 1, fragments(slides.length - 1).length); break;
      case "f": toggleFullscreen(); break;
      default: return;
    }
    e.preventDefault();
  });
  document.addEventListener("click", function (e) {
    if (e.button === 0 && !e.target.closest("a")) next();
  });
  window.addEventListener("hashchange", function () {
    if (indexFromHash() !== current) show(indexFromHash(), 0);
  });
  window.addEventListener("resize", fit);

  window.sld = { visibleCount: function () { return visibleCount(current); } };

  var restored = 0;
  try {
    restored = parseInt(sessionStorage.getItem("sld-fragments") || "0", 10) || 0;
    sessionStorage.removeItem("sld-fragments");
  } catch (e) {}
  fit();
  show(indexFromHash(), restored);
})();
