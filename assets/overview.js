(function () {
  var sld = window.sld;
  if (!sld) return;
  var overlay = null;
  var thumbs = [];
  var selected = 0;
  var digits = "";
  var digitsTimer = null;
  var indicator = null;

  function clamp(value, min, max) {
    return Math.max(min, Math.min(max, value));
  }
  function columns() {
    var top = thumbs[0].offsetTop;
    var count = thumbs.filter(function (t) { return t.offsetTop === top; }).length;
    return Math.max(1, count);
  }
  function isOpen() {
    return overlay !== null;
  }
  function scaleThumbs() {
    thumbs.forEach(function (thumb) {
      thumb.querySelector(".slide").style.transform = "scale(" + thumb.clientWidth / 1280 + ")";
    });
  }
  function select(i) {
    selected = clamp(i, 0, thumbs.length - 1);
    thumbs.forEach(function (t, n) { t.classList.toggle("selected", n === selected); });
    thumbs[selected].scrollIntoView({ block: "nearest" });
  }
  function jump(i) {
    close();
    sld.go(i, 0);
  }
  function open() {
    overlay = document.createElement("div");
    overlay.className = "sld-overview";
    thumbs = sld.slides.map(function (slide, i) {
      var thumb = document.createElement("button");
      thumb.type = "button";
      thumb.className = "sld-thumb" + (i === sld.current() ? " current" : "");
      var clone = slide.cloneNode(true);
      clone.classList.remove("active");
      Array.prototype.slice.call(clone.querySelectorAll(".fragment")).forEach(function (f) {
        f.classList.add("visible");
      });
      var label = document.createElement("span");
      label.className = "sld-thumb-label";
      label.textContent = String(i + 1);
      thumb.appendChild(clone);
      thumb.appendChild(label);
      thumb.addEventListener("click", function () { jump(i); });
      overlay.appendChild(thumb);
      return thumb;
    });
    // Clicks inside the overview must not reach the page's "click for next".
    overlay.addEventListener("click", function (e) { e.stopPropagation(); });
    document.body.appendChild(overlay);
    scaleThumbs();
    select(sld.current());
  }
  function close() {
    if (overlay) overlay.remove();
    overlay = null;
    thumbs = [];
  }

  function showDigits() {
    if (!indicator) {
      indicator = document.createElement("div");
      indicator.className = "sld-jump";
      document.body.appendChild(indicator);
    }
    indicator.textContent = "Go to " + digits;
    indicator.hidden = digits === "";
    clearTimeout(digitsTimer);
    digitsTimer = setTimeout(clearDigits, 3000);
  }
  function clearDigits() {
    digits = "";
    if (indicator) indicator.hidden = true;
  }

  function handleOverview(key) {
    switch (key) {
      case "ArrowRight": select(selected + 1); break;
      case "ArrowLeft": select(selected - 1); break;
      case "ArrowDown": select(selected + columns()); break;
      case "ArrowUp": select(selected - columns()); break;
      case "Home": select(0); break;
      case "End": select(thumbs.length - 1); break;
      case "Enter": case " ": jump(selected); break;
      case "Escape": case "o": close(); break;
      case "f": return false;
    }
    return true;
  }
  function handleDigits(key) {
    if (/^[0-9]$/.test(key)) {
      digits += key;
      showDigits();
      if (isOpen()) select(parseInt(digits, 10) - 1);
      return true;
    }
    if (digits === "") return false;
    if (key === "Enter") {
      var page = parseInt(digits, 10);
      clearDigits();
      close();
      if (page >= 1) sld.go(page - 1, 0);
    } else if (key === "Backspace") {
      digits = digits.slice(0, -1);
      showDigits();
      if (isOpen() && digits !== "") select(parseInt(digits, 10) - 1);
    } else if (key === "Escape") {
      clearDigits();
    } else {
      clearDigits();
      return false;
    }
    return true;
  }

  // Runs in the capture phase so these keys do not also move the slides.
  document.addEventListener("keydown", function (e) {
    if (e.altKey || e.ctrlKey || e.metaKey) return;
    var handled;
    if (isOpen()) handled = handleDigits(e.key) || handleOverview(e.key);
    else if (e.key === "o") { open(); handled = true; }
    else handled = handleDigits(e.key);
    if (handled) {
      e.preventDefault();
      e.stopImmediatePropagation();
    }
  }, true);
  window.addEventListener("resize", function () { if (isOpen()) scaleThumbs(); });
})();
