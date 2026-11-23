(function () {
  var slides = Array.prototype.slice.call(document.querySelectorAll(".slide"));
  if (slides.length === 0) return;
  var WIDTH = 1280;
  var HEIGHT = 720;

  var MIN_RATIO = 0.6;
  var fitEnabled = !document.body.classList.contains("sld-no-fit");

  // offsetTop/offsetWidth are layout sizes, unaffected by the fit-to-window
  // scale, so they can be compared with the 1280x720 frame directly. Content
  // must stay inside the padding, where the header and footer sit.
  function exceeds(slide) {
    var style = getComputedStyle(slide);
    var top = parseFloat(style.paddingTop);
    var bottom = HEIGHT - parseFloat(style.paddingBottom);
    var right = WIDTH - parseFloat(style.paddingRight);
    return Array.prototype.slice.call(slide.children).some(function (child) {
      if (child.matches(".sld-bg, .page-number, .sld-header, .sld-footer, .notes")) return false;
      return child.offsetTop < top || child.offsetTop + child.offsetHeight > bottom ||
        child.offsetLeft + child.offsetWidth > right;
    });
  }
  // Hidden slides have no layout, so a fully revealed copy is measured.
  function withLayout(slide, fn) {
    if (getComputedStyle(slide).display !== "none") return fn(slide);
    var host = document.createElement("div");
    host.className = "sld-measure";
    var copy = slide.cloneNode(true);
    copy.classList.add("active");
    Array.prototype.slice.call(copy.querySelectorAll(".fragment")).forEach(function (f) {
      f.classList.add("visible");
    });
    host.appendChild(copy);
    document.body.appendChild(host);
    var result = fn(copy);
    host.remove();
    return result;
  }
  // Every font size inside a slide is in em, so lowering the slide's
  // font-size shrinks the whole content. Binary search for the largest size
  // that fits, down to MIN_RATIO of the theme's size.
  function fit(el) {
    el.style.fontSize = "";
    if (!exceeds(el)) return { size: "", over: false };
    if (!fitEnabled) return { size: "", over: true };
    var hi = parseFloat(getComputedStyle(el).fontSize);
    var lo = hi * MIN_RATIO;
    el.style.fontSize = lo + "px";
    if (exceeds(el)) return { size: lo + "px", over: true };
    while (hi - lo > 0.5) {
      var mid = (lo + hi) / 2;
      el.style.fontSize = mid + "px";
      if (exceeds(el)) hi = mid;
      else lo = mid;
    }
    return { size: lo + "px", over: false };
  }
  function check() {
    var pages = [];
    slides.forEach(function (slide, i) {
      var result = withLayout(slide, fit);
      slide.style.fontSize = result.size;
      slide.classList.toggle("sld-overflow", result.over);
      if (result.over) pages.push(i + 1);
    });
    document.documentElement.setAttribute("data-sld-overflow", pages.join(","));
    window.dispatchEvent(new Event("sld:overflow"));
  }

  check();
  if (document.fonts && document.fonts.ready) document.fonts.ready.then(check);
  window.addEventListener("load", check);
})();
