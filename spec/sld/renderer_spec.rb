# frozen_string_literal: true

RSpec.describe Sld::Renderer do
  let(:deck) { Sld::Deck.parse("---\ntitle: <Talk>\npaginate: true\n---\n# Hello\n---\n## Agenda\n\n* one\n") }

  describe "present mode" do
    subject(:html) { described_class.new(deck).render }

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
      html = described_class.new(Sld::Deck.parse("# A\n")).render
      expect(html).not_to include("page-number\">")
    end

    it "uses the dark theme from frontmatter" do
      html = described_class.new(Sld::Deck.parse("---\ntheme: dark\n---\n# A\n")).render
      expect(html).to include(%(class="sld-present theme-dark"))
    end

    it "falls back to the default theme for unknown names" do
      html = described_class.new(Sld::Deck.parse("---\ntheme: <x>\n---\n# A\n")).render
      expect(html).to include(%(class="sld-present theme-default"))
    end

    it "uses ja as the default lang" do
      html = described_class.new(Sld::Deck.parse("# A\n"), default_lang: "ja").render
      expect(html).to include(%(<html lang="ja">))
    end

    it "uses the given default lang" do
      html = described_class.new(Sld::Deck.parse("# A\n"), default_lang: "en").render
      expect(html).to include(%(<html lang="en">))
    end

    it "prefers lang in frontmatter over the default lang" do
      html = described_class.new(Sld::Deck.parse("---\nlang: fr\n---\n# A\n"), default_lang: "en").render
      expect(html).to include(%(<html lang="fr">))
    end

    it "includes live reload when requested" do
      expect(described_class.new(deck, live_reload: true).render).to include("__mtime")
    end
  end

  describe "print mode" do
    subject(:html) { described_class.new(deck, mode: :print, base_href: "file:///tmp/deck/").render }

    it "uses the print body class and page size" do
      expect(html).to include(%(<body class="sld-print theme-default">))
      expect(html).to include("size: 1280px 720px")
    end

    it "does not include the navigation script" do
      expect(html).not_to include("ArrowRight")
    end

    it "includes page numbers even without paginate" do
      html = described_class.new(Sld::Deck.parse("# A\n---\n# B\n"), mode: :print).render
      expect(html).to include(%(<footer class="page-number">1 / 2</footer>))
        .and include(%(<footer class="page-number">2 / 2</footer>))
    end

    it "includes page numbers even when paginate is false" do
      html = described_class.new(Sld::Deck.parse("---\npaginate: false\n---\n# A\n"), mode: :print).render
      expect(html).to include(%(<footer class="page-number">1 / 1</footer>))
    end

    it "sets the base href" do
      expect(html).to include(%(<base href="file:///tmp/deck/">))
    end
  end
end
