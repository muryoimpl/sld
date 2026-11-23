# frozen_string_literal: true

require "tmpdir"

RSpec.describe Sld::Pdf do
  def pdf(env: {}, executables: [])
    described_class.new("/work/deck.md", "out.pdf", env: env, executable: ->(path) { executables.include?(path) })
  end

  describe "#find_chrome" do
    it "prefers SLD_CHROME" do
      expect(pdf(env: { "SLD_CHROME" => "/opt/chrome" }, executables: ["/opt/chrome"]).find_chrome)
        .to eq("/opt/chrome")
    end

    it "fails when SLD_CHROME is not executable" do
      expect { pdf(env: { "SLD_CHROME" => "/opt/chrome" }).find_chrome }
        .to raise_error(Sld::Error, /SLD_CHROME/)
    end

    it "searches candidates in PATH" do
      finder = pdf(env: { "PATH" => "/usr/local/bin:/usr/bin" }, executables: ["/usr/bin/chromium"])
      expect(finder.find_chrome).to eq("/usr/bin/chromium")
    end

    it "falls back to the macOS application" do
      expect(pdf(executables: [described_class::MAC_CHROME]).find_chrome).to eq(described_class::MAC_CHROME)
    end

    it "fails with a hint when nothing is found" do
      expect { pdf.find_chrome }.to raise_error(Sld::Error, /Chrome/)
    end
  end

  describe "#command" do
    it "builds a headless print-to-pdf command" do
      expect(pdf.command("/bin/chrome", "/tmp/a.html")).to eq(
        ["/bin/chrome", "--headless=new", "--disable-gpu", "--no-pdf-header-footer",
         "--virtual-time-budget=5000", "--print-to-pdf=#{File.expand_path('out.pdf')}", "file:///tmp/a.html"]
      )
    end
  end

  describe "#dump_command" do
    it "builds a headless command that prints the rendered DOM" do
      expect(pdf.dump_command("/bin/chrome", "/tmp/a.html")).to eq(
        ["/bin/chrome", "--headless=new", "--disable-gpu", "--virtual-time-budget=5000", "--dump-dom",
         "file:///tmp/a.html"]
      )
    end
  end

  describe ".overflow_pages" do
    it "reads the overflowing pages from the rendered DOM" do
      expect(described_class.overflow_pages(%(<html lang="ja" data-sld-overflow="2,5"><head>))).to eq([2, 5])
    end

    it "returns no pages when nothing overflows or the mark is missing" do
      expect(described_class.overflow_pages(%(<html data-sld-overflow="">))).to eq([])
      expect(described_class.overflow_pages("<html>")).to eq([])
    end
  end

  describe "#print_html" do
    it "renders print mode with the markdown directory as base and its theme" do
      Dir.mktmpdir do |dir|
        path = File.join(dir, "deck.md")
        File.write(path, "---\ntheme: my.css\n---\n# A\n")
        File.write(File.join(dir, "my.css"), "/* mine */\n")
        html = described_class.new(path, "out.pdf", env: {}).print_html
        expect(html).to include(%(<base href="file://#{dir}/">)).and include("sld-print").and include("/* mine */")
      end
    end

    it "uses SLD_THEME from the given env" do
      Dir.mktmpdir do |dir|
        path = File.join(dir, "deck.md")
        File.write(path, "# A\n")
        html = described_class.new(path, "out.pdf", env: { "SLD_THEME" => "dark" }).print_html
        expect(html).to include("theme-dark")
      end
    end
  end
end
