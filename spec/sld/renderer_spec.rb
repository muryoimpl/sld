# frozen_string_literal: true

require "fileutils"
require "tmpdir"

RSpec.describe Sld::Renderer do
  def render(markdown, env: {}, **)
    described_class.new(Sld::Deck.parse(markdown), env: env, **).render
  end

  let(:markdown) { "---\ntitle: <Talk>\npaginate: true\n---\n# Hello\n---\n## Agenda\n\n* one\n" }

  describe "present mode" do
    subject(:html) { render(markdown) }

    it "renders a complete HTML document with an escaped title" do
      expect(html).to start_with("<!DOCTYPE html>")
      expect(html).to include("<title>&lt;Talk&gt;</title>")
    end

    it "renders each slide as a section" do
      expect(html.scan('<section class="slide').length).to eq(2)
      expect(html).to include('<li class="fragment">one</li>')
    end

    it "marks heading-only slides as lead" do
      expect(html).to include(%(<section class="slide lead" data-index="1">))
      expect(html).to include(%(<section class="slide" data-index="2">))
    end

    it "includes page numbers when paginate is true" do
      expect(html).to include(%(<footer class="page-number">1 / 2</footer>))
    end

    it "embeds the present script and the 16:9 canvas" do
      expect(html).to include(%(<body class="sld-present theme-default">))
      expect(html).to include("ArrowRight")
      expect(html).to include("width: 1280px")
    end

    it "does not include live reload by default" do
      expect(html).not_to include("__mtime")
    end
  end

  describe "options" do
    it "omits page numbers without paginate" do
      expect(render("# A\n")).not_to include("page-number\">")
    end

    it "renders the header and footer from frontmatter on every slide" do
      html = render("---\nheader: \"**Talk** <x>\"\nfooter: \"@me\"\n---\n# A\n---\n# B\n")
      expect(html.scan(%(<header class="sld-header"><strong>Talk</strong> &lt;x&gt;</header>)).length).to eq(2)
      expect(html.scan(%(<footer class="sld-footer">@me</footer>)).length).to eq(2)
    end

    it "hides the header, footer and page number on a slide with only a background image" do
      html = render("---\nheader: H\nfooter: F\npaginate: true\n---\n![bg](a.png)\n---\n![bg](b.png)\n\n# Text\n")
      full, text = html.split('<section class="slide').drop(1)
      expect(full).not_to include("sld-header", "sld-footer", "page-number")
      expect(text).to include("sld-header", "sld-footer", "page-number")
    end

    it "omits the header and footer when they are not set" do
      html = render("# A\n")
      expect(html).not_to include("sld-header\">")
      expect(html).not_to include("sld-footer\">")
    end

    it "disables auto-fit with fit: false" do
      expect(render("---\nfit: false\n---\n# A\n")).to include(%(<body class="sld-present theme-default sld-no-fit">))
    end

    it "includes live reload when requested" do
      expect(render(markdown, live_reload: true)).to include("__mtime")
    end
  end

  describe "theme" do
    it "uses the dark theme from frontmatter" do
      expect(render("---\ntheme: dark\n---\n# A\n")).to include(%(class="sld-present theme-dark"))
    end

    it "falls back to the default theme for unknown names" do
      expect(render("---\ntheme: <x>\n---\n# A\n")).to include(%(class="sld-present theme-default"))
    end

    it "uses SLD_THEME as the default theme" do
      expect(render("# A\n", env: { "SLD_THEME" => "dark" })).to include(%(class="sld-present theme-dark"))
    end

    it "prefers SLD_THEME over theme in frontmatter" do
      html = render("---\ntheme: default\n---\n# A\n", env: { "SLD_THEME" => "dark" })
      expect(html).to include(%(class="sld-present theme-dark"))
    end

    it "uses theme in frontmatter when SLD_THEME is unknown" do
      html = render("---\ntheme: dark\n---\n# A\n", env: { "SLD_THEME" => "nope" })
      expect(html).to include(%(class="sld-present theme-dark"))
    end

    it "ignores an unknown SLD_THEME" do
      expect(render("# A\n", env: { "SLD_THEME" => "nope" })).to include(%(class="sld-present theme-default"))
    end

    it "embeds only the selected theme CSS after the base CSS" do
      html = render("---\ntheme: dark\n---\n# A\n")
      dark = Sld::Assets::BUILTIN_THEMES["dark"]
      expect(html).to include(dark)
      expect(html).not_to include(Sld::Assets::BUILTIN_THEMES["default"])
      expect(html.index(Sld::Assets::BASE_CSS)).to be < html.index(dark)
    end

    it "embeds a theme CSS file next to the deck" do
      Dir.mktmpdir do |dir|
        File.write(File.join(dir, "deck.md"), "---\ntheme: my.css\n---\n# A\n")
        File.write(File.join(dir, "my.css"), ":root { --accent: #123456; }\n")
        html = described_class.new(Sld::Deck.load(File.join(dir, "deck.md")), env: {}).render
        expect(html).to include(":root { --accent: #123456; }").and include(%(class="sld-present theme-custom"))
      end
    end
  end

  describe "lang" do
    it "uses ja by default" do
      expect(render("# A\n")).to include(%(<html lang="ja">))
    end

    it "uses SLD_LANG as the default lang" do
      expect(render("# A\n", env: { "SLD_LANG" => "en" })).to include(%(<html lang="en">))
    end

    it "prefers SLD_LANG over lang in frontmatter" do
      expect(render("---\nlang: fr\n---\n# A\n", env: { "SLD_LANG" => "en" })).to include(%(<html lang="en">))
    end

    it "uses lang in frontmatter when SLD_LANG is empty" do
      expect(render("---\nlang: fr\n---\n# A\n", env: { "SLD_LANG" => "" })).to include(%(<html lang="fr">))
    end
  end

  describe "background images" do
    it "renders a background layer at the start of the slide" do
      expect(render("![bg](a.png)\n# A\n")).to include(
        %(<section class="slide lead" data-index="1">\n<div class="sld-bg">) +
        %(<div style="background-image:url('a.png');background-size:cover"></div></div>\n<h1>A</h1>)
      )
    end

    it "puts several backgrounds in one layer" do
      html = render("![bg](a.png)\n![bg](b.png)\n")
      expect(html.scan("background-image").length).to eq(2)
      expect(html.scan(%(<div class="sld-bg">)).length).to eq(1)
    end

    it "splits the slide when a background is on the left or right" do
      expect(render("![bg right:40%](a.png)\n## A\n- b\n"))
        .to include(%(<section class="slide bg-split-right" data-index="1" style="--bg-split:512px">))
    end

    it "uses half of the slide for a split without a width" do
      expect(render("![bg left](a.png)\n## A\n- b\n"))
        .to include(%(class="slide bg-split-left" data-index="1" style="--bg-split:640px"))
    end

    it "keeps backgrounds in print mode" do
      expect(render("![bg](a.png)\n# A\n", mode: :print)).to include(%(<div class="sld-bg">))
    end
  end

  describe "speaker notes" do
    let(:noted) { "# Title\n<!-- say hello -->\n---\n## B\n<!--\n- one\n-->\n<!-- two -->\n" }

    it "renders notes as an aside in each slide" do
      html = render(noted)
      expect(html).to include(%(<aside class="notes">\n<p>say hello</p>\n</aside>\n</section>))
      expect(html).to include(%(<aside class="notes">\n<ul>\n<li>one</li>\n</ul>\n<p>two</p>\n</aside>))
    end

    it "keeps heading-only slides with notes as lead" do
      expect(render(noted)).to include(%(<section class="slide lead" data-index="1">))
    end

    it "omits the aside for slides without notes" do
      expect(render("# A\n")).not_to include("<aside")
    end

    it "does not include notes in print mode" do
      html = render(noted, mode: :print)
      expect(html).not_to include("<aside")
      expect(html).not_to include("say hello")
    end

    it "embeds the presenter view in present mode only" do
      expect(render("# A\n")).to include(Sld::Assets::PRESENTER_CSS).and include(Sld::Assets::PRESENTER_JS)
      expect(render("# A\n", mode: :print)).not_to include(Sld::Assets::PRESENTER_JS)
    end
  end

  describe "slide overview" do
    it "embeds the overview in present mode after the presenter script" do
      html = render("# A\n")
      expect(html).to include(Sld::Assets::OVERVIEW_CSS).and include(Sld::Assets::OVERVIEW_JS)
      expect(html.index(Sld::Assets::OVERVIEW_JS)).to be > html.index(Sld::Assets::PRESENTER_JS)
    end

    it "does not embed the overview in print mode" do
      expect(render("# A\n", mode: :print)).not_to include(Sld::Assets::OVERVIEW_JS)
    end
  end

  describe "overflow detection" do
    it "embeds the overflow check in present and print modes" do
      expect(render("# A\n")).to include(Sld::Assets::OVERFLOW_JS)
      expect(render("# A\n", mode: :print)).to include(Sld::Assets::OVERFLOW_JS)
    end

    it "marks the page for showing overflow only with live reload" do
      expect(render("# A\n", live_reload: true)).to include(%(<body class="sld-present sld-dev theme-default">))
      expect(render("# A\n")).to include(%(<body class="sld-present theme-default">))
    end
  end

  describe "syntax highlighting" do
    let(:code) { "```ruby\nputs 1\n```\n" }

    it "embeds highlight.js when a code block has a language" do
      html = render(code)
      expect(html).to include("Highlight.js v11").and include(Sld::Assets::HIGHLIGHT_INIT_JS)
    end

    it "runs highlight.js after the slides" do
      html = render(code)
      expect(html.index("Highlight.js v11")).to be > html.index("<section")
    end

    it "does not embed highlight.js without language code blocks" do
      expect(render("```\nplain\n```\n")).not_to include("Highlight.js")
      expect(render("# A\n")).not_to include("Highlight.js")
    end

    it "embeds highlight.js in print mode too" do
      expect(render(code, mode: :print)).to include("Highlight.js v11")
    end

    it "escapes closing script tags inside embedded scripts" do
      stub_const("Sld::Assets::HIGHLIGHT_JS", %(var s = "</script>";\n))
      expect(render(code)).to include(%(var s = "<\\/script>";))
    end
  end

  describe "print mode" do
    subject(:html) { render(markdown, mode: :print, base_href: "file:///tmp/deck/") }

    it "uses the print body class and page size" do
      expect(html).to include(%(<body class="sld-print theme-default">))
      expect(html).to include("size: 1280px 720px")
    end

    it "does not include the navigation script" do
      expect(html).not_to include("ArrowRight")
    end

    it "includes page numbers even without paginate" do
      expect(render("# A\n---\n# B\n", mode: :print))
        .to include(%(<footer class="page-number">1 / 2</footer>))
        .and include(%(<footer class="page-number">2 / 2</footer>))
    end

    it "includes page numbers even when paginate is false" do
      expect(render("---\npaginate: false\n---\n# A\n", mode: :print))
        .to include(%(<footer class="page-number">1 / 1</footer>))
    end

    it "sets the base href" do
      expect(html).to include(%(<base href="file:///tmp/deck/">))
    end
  end

  describe "image embedding" do
    let(:markdown) { "---\nheader: \"![](logo.svg)\"\n---\n![](a.svg)\n\n![bg](a.svg)\n" }

    let(:dir) { Dir.mktmpdir }

    before { %w[a.svg logo.svg].each { |name| File.write(File.join(dir, name), "<svg></svg>") } }

    after { FileUtils.remove_entry(dir) }

    it "embeds images in the slides, backgrounds and header with an embedder" do
      html = render(markdown, embedder: Sld::ImageEmbedder.new(dir))
      expect(html.scan("data:image/svg+xml;base64,PHN2Zz48L3N2Zz4=").length).to eq(3)
      expect(html).not_to include(%(src="a.svg"))
    end

    it "keeps image paths without an embedder" do
      expect(render(markdown)).to include(%(src="a.svg"), "url('a.svg')", %(src="logo.svg"))
    end
  end
end
