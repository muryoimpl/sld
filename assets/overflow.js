(function () {
  var slides = Array.prototype.slice.call(document.querySelectorAll(".slide"));
  if (slides.length === 0) return;
  var WIDTH = 1280;
  var HEIGHT = 720;

  // offsetTop/offsetWidth are layout sizes, unaffected by the fit-to-window
  // scale, so they can be compared with the 1280x720 frame directly.
  function exceeds(slide) {
    return Array.prototype.slice.call(slide.children).some(function (child) {
      if (child.matches(".sld-bg, .page-number, .sld-header, .sld-footer, .notes")) return false;
      return child.offsetTop < 0 || child.offsetTop + child.offsetHeight > HEIGHT ||
        child.offsetLeft + child.offsetWidth > WIDTH;
    });
  }
  // Hidden slides have no layout, so a fully revealed copy is measured.
  function overflows(slide) {
    if (getComputedStyle(slide).display !== "none") return exceeds(slide);
    var host = document.createElement("div");
    host.className = "sld-measure";
    var copy = slide.cloneNode(true);
    copy.classList.add("active");
    Array.prototype.slice.call(copy.querySelectorAll(".fragment")).forEach(function (f) {
      f.classList.add("visible");
    });
    host.appendChild(copy);
    document.body.appendChild(host);
    var result = exceeds(copy);
    host.remove();
    return result;
  }
  function check() {
    var pages = [];
    slides.forEach(function (slide, i) {
      var over = overflows(slide);
      slide.classList.toggle("sld-overflow", over);
      if (over) pages.push(i + 1);
    });
    document.documentElement.setAttribute("data-sld-overflow", pages.join(","));
    window.dispatchEvent(new Event("sld:overflow"));
  }

  check();
  if (document.fonts && document.fonts.ready) document.fonts.ready.then(check);
  window.addEventListener("load", check);
})();
