(function () {
  var slides = Array.prototype.slice.call(document.querySelectorAll(".slide"));
  if (slides.length === 0) return;
  var WIDTH = 1280;
  var HEIGHT = 720;

  var MIN_RATIO = 0.6;
  var IMG_MAX = 520;
  var IMG_MIN_RATIO = 0.4;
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
  // Binary search for the largest value in [lo, hi] at which the slide fits.
  function largestFitting(el, lo, hi, apply) {
    apply(lo);
    if (exceeds(el)) return { value: lo, over: true };
    while (hi - lo > 0.5) {
      var mid = (lo + hi) / 2;
      apply(mid);
      if (exceeds(el)) hi = mid;
      else lo = mid;
    }
    apply(lo);
    return { value: lo, over: false };
  }
  // Images without an explicit size shrink first, down to IMG_MIN_RATIO, so
  // that a large image does not make the text small. Every font size inside a
  // slide is in em, so lowering the slide's font-size then shrinks the text,
  // down to MIN_RATIO of the theme's size.
  function fit(el) {
    el.style.fontSize = "";
    el.style.removeProperty("--sld-img-max");
    var result = { size: "", img: "", over: false };
    if (!exceeds(el)) return result;
    result.over = true;
    if (!fitEnabled) return result;
    if (el.querySelector("img:not([style])")) {
      var img = largestFitting(el, IMG_MAX * IMG_MIN_RATIO, IMG_MAX, function (v) {
        el.style.setProperty("--sld-img-max", v + "px");
      });
      result.img = img.value + "px";
      if (!img.over) return { size: "", img: result.img, over: false };
    }
    var hi = parseFloat(getComputedStyle(el).fontSize);
    var text = largestFitting(el, hi * MIN_RATIO, hi, function (v) {
      el.style.fontSize = v + "px";
    });
    return { size: text.value + "px", img: result.img, over: text.over };
  }
  function check() {
    var pages = [];
    slides.forEach(function (slide, i) {
      var result = withLayout(slide, fit);
      slide.style.fontSize = result.size;
      if (result.img) slide.style.setProperty("--sld-img-max", result.img);
      else slide.style.removeProperty("--sld-img-max");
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
