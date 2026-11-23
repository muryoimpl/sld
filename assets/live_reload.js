(function () {
  var last = null;
  function poll() {
    fetch("/__mtime", { cache: "no-store" })
      .then(function (r) { return r.text(); })
      .then(function (t) {
        if (last !== null && t !== last) {
          try { sessionStorage.setItem("sld-fragments", String(window.sld ? window.sld.visibleCount() : 0)); } catch (e) {}
          location.reload();
          return;
        }
        last = t;
        setTimeout(poll, 1000);
      })
      .catch(function () { setTimeout(poll, 2000); });
  }
  poll();
})();
