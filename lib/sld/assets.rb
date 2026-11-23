# frozen_string_literal: true

module Sld
  module Assets
    THEMES = %w[default dark].freeze

    BASE_CSS = <<~CSS
      :root { --scale: 1; }
      .theme-default {
        --bg: #ffffff; --fg: #1f2328; --accent: #c0392b; --muted: #6e7781;
        --code-bg: #f3f4f6; --code-fg: #1f2328; --border: #d0d7de; --quote: #57606a;
      }
      .theme-dark {
        --bg: #1b1d23; --fg: #e6e6e6; --accent: #ff7b72; --muted: #8b949e;
        --code-bg: #2d313a; --code-fg: #e6e6e6; --border: #3d424d; --quote: #a8b1bb;
      }
      * { box-sizing: border-box; }
      html, body { margin: 0; padding: 0; }
      .slide {
        width: 1280px; height: 720px; overflow: hidden; position: relative;
        padding: 64px 88px; background: var(--bg); color: var(--fg);
        font-family: "Hiragino Sans", "Hiragino Kaku Gothic ProN", "Noto Sans JP", "Noto Sans CJK JP",
          "Yu Gothic", Meiryo, sans-serif;
        font-size: 32px; line-height: 1.5;
        display: flex; flex-direction: column; justify-content: flex-start;
      }
      .slide.lead { justify-content: center; align-items: center; text-align: center; }
      .slide h1, .slide h2, .slide h3, .slide h4, .slide h5, .slide h6 { margin: 0 0 0.5em; line-height: 1.25; }
      .slide h1 { font-size: 60px; color: var(--accent); }
      .slide h2 { font-size: 48px; border-bottom: 3px solid var(--accent); padding-bottom: 0.15em; }
      .slide h3 { font-size: 40px; }
      .slide h4, .slide h5, .slide h6 { font-size: 34px; }
      .slide.lead h2 { border-bottom: none; color: var(--muted); }
      .slide p { margin: 0 0 0.6em; }
      .slide ul, .slide ol { margin: 0 0 0.6em; padding-left: 1.3em; }
      .slide li { margin: 0.15em 0; }
      .slide li > ul, .slide li > ol { margin: 0; font-size: 0.9em; }
      .slide a { color: var(--accent); }
      .slide code {
        font-family: "SFMono-Regular", Consolas, "Liberation Mono", Menlo, monospace;
        background: var(--code-bg); color: var(--code-fg); border-radius: 6px; padding: 0.1em 0.3em; font-size: 0.85em;
      }
      .slide pre {
        background: var(--code-bg); border-radius: 10px; padding: 0.6em 0.8em; margin: 0 0 0.6em;
        font-size: 24px; line-height: 1.45; overflow: hidden; white-space: pre-wrap; word-break: break-all;
      }
      .slide pre code { background: none; padding: 0; font-size: 1em; }
      .slide blockquote {
        margin: 0 0 0.6em; padding: 0.2em 0.8em; border-left: 8px solid var(--border); color: var(--quote);
      }
      .slide blockquote > :last-child { margin-bottom: 0; }
      .slide table { border-collapse: collapse; margin: 0 0 0.6em; font-size: 0.85em; }
      .slide th, .slide td { border: 2px solid var(--border); padding: 0.25em 0.7em; }
      .slide th { background: var(--code-bg); }
      .slide img { max-width: 100%; max-height: 520px; object-fit: contain; }
      .slide del { color: var(--muted); }
      .page-number { position: absolute; right: 36px; bottom: 20px; font-size: 20px; color: var(--muted); }
    CSS

    PRESENT_CSS = <<~CSS
      html, body { width: 100%; height: 100%; overflow: hidden; background: #000; }
      .sld-present .slide {
        display: none; position: absolute; left: 50%; top: 50%;
        transform: translate(-50%, -50%) scale(var(--scale)); transform-origin: center center;
      }
      .sld-present .slide.active { display: flex; }
      .sld-present .fragment { opacity: 0; transition: opacity 0.2s ease; }
      .sld-present .fragment.visible { opacity: 1; }
    CSS

    PRINT_CSS = <<~CSS
      @page { size: 1280px 720px; margin: 0; }
      html, body { background: #fff; -webkit-print-color-adjust: exact; print-color-adjust: exact; }
      .sld-print .slide { break-after: page; page-break-after: always; }
      .sld-print .slide:last-child { break-after: auto; page-break-after: auto; }
    CSS

    PRESENT_JS = <<~JS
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
    JS

    LIVE_RELOAD_JS = <<~JS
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
    JS
  end
end
