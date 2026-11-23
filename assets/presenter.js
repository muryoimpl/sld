(function () {
  var sld = window.sld;
  if (!sld) return;
  var isPresenter = new URLSearchParams(location.search).has("presenter");
  // The other window: the presenter view for the audience window, and the
  // audience window (window.opener) for the presenter view. postMessage is
  // used instead of BroadcastChannel because it also works with file:// URLs.
  var peer = isPresenter ? window.opener : null;

  function send(type) {
    if (!peer || peer.closed) return;
    peer.postMessage({ sld: type, index: sld.current(), revealed: sld.visibleCount() }, "*");
  }

  sld.onChange(function (source) {
    if (source !== "peer") send("state");
    if (isPresenter) render();
  });

  window.addEventListener("message", function (e) {
    var data = e.data;
    if (!data || typeof data.sld !== "string") return;
    if (isPresenter && e.source !== window.opener) return;
    if (!isPresenter) peer = e.source;
    if (data.sld === "hello") { send("state"); return; }
    if (data.sld === "state") sld.go(data.index, data.revealed, "peer");
  });

  if (!isPresenter) {
    document.addEventListener("keydown", function (e) {
      if (e.key !== "p" || e.altKey || e.ctrlKey || e.metaKey) return;
      var url = new URL(location.href);
      url.searchParams.set("presenter", "1");
      url.hash = "#" + (sld.current() + 1);
      peer = window.open(url.toString(), "sld-presenter", "width=1280,height=800");
      e.preventDefault();
    });
    return;
  }

  var startedAt = Date.now();
  var root = document.createElement("div");
  root.className = "sld-presenter";
  root.innerHTML =
    '<div class="sld-pane sld-current"></div>' +
    '<div class="sld-side">' +
    '<div class="sld-label">Next</div><div class="sld-pane sld-next"></div>' +
    '<div class="sld-label">Notes</div><div class="sld-notes"></div>' +
    "</div>" +
    '<div class="sld-bar"><span class="sld-page"></span>' +
    '<button type="button" class="sld-timer" title="Reset"></button>' +
    '<span class="sld-clock"></span></div>';
  document.body.appendChild(root);
  document.body.classList.add("sld-presenter-mode");
  document.title = "Presenter - " + document.title;

  function pad(n) { return (n < 10 ? "0" : "") + n; }
  function tick() {
    var elapsed = Math.floor((Date.now() - startedAt) / 1000);
    root.querySelector(".sld-timer").textContent = pad(Math.floor(elapsed / 60)) + ":" + pad(elapsed % 60);
    var now = new Date();
    root.querySelector(".sld-clock").textContent = pad(now.getHours()) + ":" + pad(now.getMinutes());
  }
  function showIn(pane, slide, revealed) {
    pane.innerHTML = "";
    if (!slide) return;
    var clone = slide.cloneNode(true);
    clone.classList.remove("active");
    Array.prototype.slice.call(clone.querySelectorAll(".fragment")).forEach(function (f, n) {
      f.classList.toggle("visible", n < revealed);
    });
    pane.appendChild(clone);
    var scale = Math.min(pane.clientWidth / 1280, pane.clientHeight / 720);
    clone.style.left = (pane.clientWidth - 1280 * scale) / 2 + "px";
    clone.style.top = (pane.clientHeight - 720 * scale) / 2 + "px";
    clone.style.transform = "scale(" + scale + ")";
  }
  function render() {
    var i = sld.current();
    var slides = sld.slides;
    showIn(root.querySelector(".sld-current"), slides[i], sld.visibleCount());
    showIn(root.querySelector(".sld-next"), slides[i + 1], 0);
    var notes = slides[i].querySelector(".notes");
    root.querySelector(".sld-notes").innerHTML = notes ? notes.innerHTML : "";
    root.querySelector(".sld-page").textContent = (i + 1) + " / " + slides.length;
  }

  root.querySelector(".sld-timer").addEventListener("click", function () {
    startedAt = Date.now();
    tick();
  });
  window.addEventListener("resize", render);
  window.addEventListener("sld:overflow", render);
  setInterval(tick, 1000);
  // Keep saying hello so the audience window finds this window again after
  // it reloads.
  setInterval(function () { send("hello"); }, 2000);
  tick();
  render();
  send("hello");
})();
