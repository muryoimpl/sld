(function () {
  if (typeof hljs === "undefined") return;
  document.querySelectorAll('pre code[class*="language-"]').forEach(function (el) {
    var match = el.className.match(/language-([\w+#.-]+)/);
    if (match && hljs.getLanguage(match[1])) hljs.highlightElement(el);
  });
})();
