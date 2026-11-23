# frozen_string_literal: true

RSpec.describe Sld::Markdown do
  def render(text) = described_class.render(text)

  describe "paragraphs and headings" do
    it "renders a paragraph" do
      expect(render("hello *world*\n")).to eq("<p>hello <em>world</em></p>\n")
    end

    it "renders line breaks inside a paragraph as br" do
      expect(render("a\nb\n\nc\n")).to eq("<p>a<br>\nb</p>\n<p>c</p>\n")
    end

    it "renders headings h1 to h6" do
      expect(render("# A\n###### F\n")).to eq("<h1>A</h1>\n<h6>F</h6>\n")
    end

    it "does not treat #text without space as heading" do
      expect(render("#tag\n")).to eq("<p>#tag</p>\n")
    end
  end

  describe "lists" do
    it "renders an unordered list" do
      expect(render("- a\n- b\n")).to eq("<ul>\n<li>a</li>\n<li>b</li>\n</ul>\n")
    end

    it "renders an ordered list" do
      expect(render("1. a\n2. b\n")).to eq("<ol>\n<li>a</li>\n<li>b</li>\n</ol>\n")
    end

    it "renders nested lists" do
      expect(render("- a\n  - b\n  - c\n- d\n"))
        .to eq("<ul>\n<li>a\n<ul>\n<li>b</li>\n<li>c</li>\n</ul>\n</li>\n<li>d</li>\n</ul>\n")
    end

    it "marks * items as fragments" do
      expect(render("* a\n* b\n"))
        .to eq(%(<ul>\n<li class="fragment">a</li>\n<li class="fragment">b</li>\n</ul>\n))
    end

    it "marks 1) items as fragments" do
      expect(render("1) a\n")).to eq(%(<ol>\n<li class="fragment">a</li>\n</ol>\n))
    end

    it "ends a list before a paragraph separated by a blank line" do
      expect(render("- a\n\nb\n")).to eq("<ul>\n<li>a</li>\n</ul>\n<p>b</p>\n")
    end

    it "joins indented continuation lines to the item" do
      expect(render("- a\n  b\n")).to eq("<ul>\n<li>a<br>\nb</li>\n</ul>\n")
    end

    it "starts a new list when the marker changes across a blank line" do
      expect(render("- a\n\n* b\n\n1. c\n\n1) d\n")).to eq(
        "<ul>\n<li>a</li>\n</ul>\n" \
        "<ul>\n<li class=\"fragment\">b</li>\n</ul>\n" \
        "<ol>\n<li>c</li>\n</ol>\n" \
        "<ol>\n<li class=\"fragment\">d</li>\n</ol>\n"
      )
    end

    it "starts a new list when adjacent items use different markers" do
      expect(render("- a\n1. b\n")).to eq("<ul>\n<li>a</li>\n</ul>\n<ol>\n<li>b</li>\n</ol>\n")
    end

    it "keeps nested lists with a different marker inside the item" do
      expect(render("- a\n  1. b\n- c\n"))
        .to eq("<ul>\n<li>a\n<ol>\n<li>b</li>\n</ol>\n</li>\n<li>c</li>\n</ul>\n")
    end

    it "ends a paragraph when a list starts" do
      expect(render("p\n- a\n")).to eq("<p>p</p>\n<ul>\n<li>a</li>\n</ul>\n")
    end
  end

  describe "fenced code" do
    it "renders code with escaping and language class" do
      expect(render("```ruby\nputs \"<a>\"\n\n# - x\n```\n"))
        .to eq(%(<pre><code class="language-ruby">puts &quot;&lt;a&gt;&quot;\n\n# - x</code></pre>\n))
    end

    it "renders code without language" do
      expect(render("~~~\nx\n~~~\n")).to eq("<pre><code>x</code></pre>\n")
    end

    it "ends a paragraph when a fence starts" do
      expect(render("p\n```\nx\n```\n")).to eq("<p>p</p>\n<pre><code>x</code></pre>\n")
    end
  end

  describe "blockquote" do
    it "renders nested markdown inside a quote" do
      expect(render("> # T\n> a\n>\n> - b\n"))
        .to eq("<blockquote>\n<h1>T</h1>\n<p>a</p>\n<ul>\n<li>b</li>\n</ul>\n</blockquote>\n")
    end
  end

  describe "tables" do
    it "renders a GFM table with alignment" do
      md = "| A | B | C |\n|:--|:-:|--:|\n| 1 | **2** | 3 |\n"
      expect(render(md)).to eq(
        "<table>\n<thead>\n<tr><th style=\"text-align:left\">A</th><th style=\"text-align:center\">B</th>" \
        "<th style=\"text-align:right\">C</th></tr>\n</thead>\n<tbody>\n<tr><td style=\"text-align:left\">1</td>" \
        "<td style=\"text-align:center\"><strong>2</strong></td><td style=\"text-align:right\">3</td></tr>\n" \
        "</tbody>\n</table>\n"
      )
    end

    it "renders a table without outer pipes or alignment" do
      expect(render("A | B\n--- | ---\n1 | 2\n"))
        .to eq("<table>\n<thead>\n<tr><th>A</th><th>B</th></tr>\n</thead>\n<tbody>\n" \
               "<tr><td>1</td><td>2</td></tr>\n</tbody>\n</table>\n")
    end
  end

  describe "HTML comments" do
    it "removes single and multi line comments" do
      expect(render("<!-- note -->\na\n<!--\nmulti\n-->\n")).to eq("<p>a</p>\n")
    end
  end

  describe "#notes" do
    def notes(text)
      md = described_class.new(text)
      md.render
      md.notes
    end

    it "is empty without comments" do
      expect(notes("# A\n")).to eq([])
    end

    it "collects single and multi line comments" do
      expect(notes("<!-- first -->\n# A\n<!--\nsecond\nthird\n-->\n")).to eq(%W[first second\nthird])
    end

    it "removes the common indentation and keeps nested lists" do
      expect(notes("<!--\n  - a\n    - b\n-->\n")).to eq(["- a\n  - b"])
    end

    it "keeps text on the opening and closing lines" do
      expect(notes("<!-- start\nend -->\n")).to eq(["start\nend"])
    end

    it "ignores empty comments" do
      expect(notes("<!-- -->\n<!--\n\n-->\n")).to eq([])
    end

    it "does not treat comments in code blocks as notes" do
      expect(notes("```html\n<!-- code -->\n```\n")).to eq([])
    end
  end

  describe "#backgrounds" do
    def parse(text)
      md = described_class.new(text)
      [md.render, md.backgrounds]
    end

    it "collects bg images instead of rendering them" do
      html, backgrounds = parse("![bg](a.png)\n\n# A\n")
      expect(html).to eq("<h1>A</h1>\n")
      expect(backgrounds.map(&:background_html))
        .to eq([%(<div style="background-image:url('a.png');background-size:cover"></div>)])
    end

    it "collects several bg images on one line or in one paragraph" do
      _html, backgrounds = parse("![bg](a.png) ![bg](b.png)\n![bg contain](c.png)\n")
      expect(backgrounds.length).to eq(3)
    end

    it "keeps the text of a paragraph that also has bg lines" do
      html, backgrounds = parse("![bg left](a.png)\ntext\n")
      expect(html).to eq("<p>text</p>\n")
      expect(backgrounds.first.split).to eq(%w[left 50%])
    end

    it "renders bg images mixed with text inline" do
      html, backgrounds = parse("see ![bg](a.png)\n")
      expect(html).to eq(%(<p>see <img src="a.png" alt=""></p>\n))
      expect(backgrounds).to eq([])
    end

    it "escapes the background source" do
      _html, backgrounds = parse("![bg](a.png?x=1&y=2)\n")
      expect(backgrounds.first.background_html).to include("url('a.png?x=1&amp;y=2')")
    end
  end
end
