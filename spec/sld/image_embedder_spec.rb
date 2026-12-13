# frozen_string_literal: true

require "fileutils"
require "tmpdir"

RSpec.describe Sld::ImageEmbedder do
  describe ".base64" do
    ["Man", "Ma", "M", "", "hello world!", (0..255).map(&:chr).join].each do |bytes|
      it "matches pack('m0') for #{bytes.bytesize} bytes" do
        expect(described_class.base64(bytes)).to eq([bytes].pack("m0"))
      end
    end

    it "pads one and two missing bytes" do
      expect(%w[Man Ma M].map { |s| described_class.base64(s) }).to eq(%w[TWFu TWE= TQ==])
    end
  end

  describe "#embed" do
    let(:dir) { Dir.mktmpdir }
    let(:embedder) { described_class.new(dir) }
    let(:png) { "\x89PNG\r\n\x1A\n\x00\xFF".b }

    after { FileUtils.remove_entry(dir) }

    def write(name, bytes)
      path = File.join(dir, name)
      FileUtils.mkdir_p(File.dirname(path))
      File.binwrite(path, bytes)
    end

    def data_uri(type, bytes) = "data:#{type};base64,#{[bytes].pack('m0')}"

    it "embeds an img src" do
      write("images/a.png", png)
      html = embedder.embed(%(<img class="center" src="images/a.png" alt="logo">))
      expect(html).to eq(%(<img class="center" src="#{data_uri('image/png', png)}" alt="logo">))
      expect(embedder.warnings).to be_empty
    end

    it "embeds a background image" do
      write("a.svg", "<svg></svg>")
      html = embedder.embed(%(<div style="background-image:url('a.svg');background-size:cover"></div>))
      expect(html).to include("url('#{data_uri('image/svg+xml', '<svg></svg>')}')")
    end

    it "uses the extension case-insensitively" do
      write("a.JPG", "jpg")
      expect(embedder.embed(%(<img src="a.JPG" alt="">))).to include(data_uri("image/jpeg", "jpg"))
    end

    it "leaves URLs with a scheme or a host untouched" do
      html = %w[http://x/a.png https://x/a.png data:image/png;base64,AA== //x/a.png]
             .map { |src| %(<img src="#{src}" alt="">) }.join
      expect(embedder.embed(html)).to eq(html)
      expect(embedder.warnings).to be_empty
    end

    it "keeps a missing image and warns" do
      html = %(<img src="missing.png" alt="">)
      expect(embedder.embed(html)).to eq(html)
      expect(embedder.warnings).to eq(["Warning: image not found: missing.png"])
    end

    it "keeps an unsupported image type and warns" do
      write("a.bmp", "bmp")
      html = %(<div style="background-image:url('a.bmp');background-size:cover"></div>)
      expect(embedder.embed(html)).to eq(html)
      expect(embedder.warnings).to eq(["Warning: unsupported image type: a.bmp"])
    end

    it "resolves HTML-escaped and percent-encoded paths" do
      write("a&b c.png", png)
      html = embedder.embed(%(<img src="a&amp;b%20c.png" alt="">))
      expect(html).to include(data_uri("image/png", png))
    end

    it "resolves the escaped quote and parentheses of a background url" do
      write("it's (1).png", png)
      html = embedder.embed(%(<div style="background-image:url('it%27s%20%281%29.png')"></div>))
      expect(html).to include(data_uri("image/png", png))
    end

    it "keeps a path that cannot be a file name and warns" do
      html = %(<img src="a%00.png" alt=""><img src="画%E7%94%BB.png" alt="">)
      expect(embedder.embed(html)).to eq(html)
      expect(embedder.warnings)
        .to eq(["Warning: image not found: a%00.png", "Warning: image not found: 画%E7%94%BB.png"])
    end

    it "ignores a query and a fragment" do
      write("a.png", png)
      expect(embedder.embed(%(<img src="a.png?v=1#top" alt="">))).to include(data_uri("image/png", png))
    end

    it "resolves paths outside the deck directory" do
      write("shared/a.png", png)
      nested = described_class.new(File.join(dir, "deck"))
      expect(nested.embed(%(<img src="../shared/a.png" alt="">))).to include(data_uri("image/png", png))
    end

    it "warns once for an image referenced twice" do
      html = %(<img src="missing.png" alt=""><img src="missing.png" alt="">)
      embedder.embed(html)
      expect(embedder.warnings.length).to eq(1)
    end

    it "reads an image once when it is referenced twice" do
      write("a.png", png)
      allow(File).to receive(:binread).and_call_original
      embedder.embed(%(<img src="a.png" alt=""><img src="a.png" alt="">))
      expect(File).to have_received(:binread).once
    end

    it "does not touch text that only looks like an image" do
      html = %(<p><code>&lt;img src="a.png"&gt;</code> url('a.png')</p>)
      expect(embedder.embed(html)).to eq(html)
    end
  end
end
