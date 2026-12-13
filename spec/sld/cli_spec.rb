# frozen_string_literal: true

require "fileutils"
require "tmpdir"
require "stringio"

RSpec.describe Sld::CLI do
  let(:out) { StringIO.new }
  let(:err) { StringIO.new }

  def run(*args) = described_class.new(args, out: out, err: err).run

  describe "options parsing" do
    it "parses command, input and output" do
      options = described_class.new(%w[build deck.md -o out.html]).options
      expect(options).to include(command: "build", input: "deck.md", output: "out.html")
    end

    it "parses the port" do
      expect(described_class.new(%w[serve deck.md --port 8000]).options[:port]).to eq(8000)
    end

    it "uses defaults" do
      expect(described_class.new(%w[serve deck.md]).options).to include(port: 4567, output: nil, embed: true)
    end

    it "parses --no-embed" do
      expect(described_class.new(%w[build deck.md --no-embed]).options).to include(input: "deck.md", embed: false)
    end
  end

  describe "#run" do
    it "prints usage and fails without arguments" do
      expect(run).to eq(1)
      expect(err.string).to include("Usage: sld")
    end

    it "prints the version" do
      %w[version --version -v].each do |arg|
        out.truncate(0)
        out.rewind
        expect(run(arg)).to eq(0)
        expect(out.string).to eq("sld #{Sld::VERSION}\n")
      end
    end

    it "prints usage for help" do
      expect(run("help")).to eq(0)
      expect(out.string).to include("Usage: sld")
    end

    it "fails for unknown commands" do
      expect(run("foo", "a.md")).to eq(1)
      expect(err.string).to include("Unknown command: foo")
    end

    it "fails when the input file is missing" do
      expect(run("build", "/nonexistent/deck.md")).to eq(1)
      expect(err.string).to include("File not found")
    end

    describe "new" do
      it "writes the template to the given path" do
        Dir.mktmpdir do |dir|
          path = File.join(dir, "deck.md")
          expect(run("new", path)).to eq(0)
          expect(File.read(path)).to eq(Sld::TEMPLATE)
          expect(out.string).to eq("Created #{path}\n")
        end
      end

      it "does not overwrite an existing file" do
        Dir.mktmpdir do |dir|
          path = File.join(dir, "deck.md")
          File.write(path, "mine")
          expect(run("new", path)).to eq(1)
          expect(File.read(path)).to eq("mine")
          expect(err.string).to include("File already exists: #{path}")
        end
      end

      it "fails when the directory does not exist" do
        Dir.mktmpdir do |dir|
          path = File.join(dir, "missing", "deck.md")
          expect(run("new", path)).to eq(1)
          expect(err.string).to include("Directory not found: #{File.join(dir, 'missing')}")
        end
      end

      it "prints usage without a path" do
        expect(run("new")).to eq(1)
        expect(err.string).to include("Usage: sld")
      end
    end

    it "builds HTML next to the markdown by default" do
      Dir.mktmpdir do |dir|
        File.write(File.join(dir, "deck.md"), "# Hello\n")
        expect(run("build", File.join(dir, "deck.md"))).to eq(0)
        expect(File.read(File.join(dir, "deck.html"))).to include("<h1>Hello</h1>")
      end
    end

    it "resolves a theme file relative to the markdown" do
      Dir.mktmpdir do |dir|
        File.write(File.join(dir, "deck.md"), "---\ntheme: my.css\n---\n# Hello\n")
        File.write(File.join(dir, "my.css"), "/* mine */\n")
        expect(run("build", File.join(dir, "deck.md"))).to eq(0)
        expect(File.read(File.join(dir, "deck.html"))).to include("/* mine */")
      end
    end

    it "fails when the theme file is missing" do
      Dir.mktmpdir do |dir|
        File.write(File.join(dir, "deck.md"), "---\ntheme: missing.css\n---\n# Hello\n")
        expect(run("build", File.join(dir, "deck.md"))).to eq(1)
        expect(err.string).to include("Theme file not found: missing.css")
      end
    end

    it "warns about slides that overflow in the PDF" do
      Dir.mktmpdir do |dir|
        File.write(File.join(dir, "deck.md"), "# Hello\n")
        allow(Sld::Pdf).to receive(:new).and_return(instance_double(Sld::Pdf, generate: [2, 4]))
        expect(run("pdf", File.join(dir, "deck.md"))).to eq(0)
        expect(err.string).to include("sld: warning: slide 2 overflows the 16:9 frame")
          .and include("sld: warning: slide 4 overflows the 16:9 frame")
      end
    end

    context "with images" do
      let(:dir) { Dir.mktmpdir }
      let(:deck) { File.join(dir, "deck.md") }
      let(:output) { File.join(dir, "out", "deck.html") }

      before do
        File.write(deck, "![](a.png)\n\n![bg](missing.png)\n")
        File.binwrite(File.join(dir, "a.png"), "\x89PNG".b)
        Dir.mkdir(File.join(dir, "out"))
      end

      after { FileUtils.remove_entry(dir) }

      it "embeds local images and warns about missing ones" do
        expect(run("build", deck, "-o", output)).to eq(0)
        expect(File.read(output)).to include(%(src="data:image/png;base64,iVBORw=="), "url('missing.png')")
        expect(err.string).to eq("Warning: image not found: missing.png\n")
      end

      it "keeps image paths with --no-embed" do
        expect(run("build", deck, "--no-embed", "-o", output)).to eq(0)
        expect(File.read(output)).to include(%(src="a.png"))
        expect(err.string).to be_empty
      end
    end

    it "builds HTML to the given output" do
      Dir.mktmpdir do |dir|
        File.write(File.join(dir, "deck.md"), "# Hello\n")
        run("build", File.join(dir, "deck.md"), "-o", File.join(dir, "x.html"))
        expect(File.exist?(File.join(dir, "x.html"))).to be(true)
        expect(out.string).to include("x.html")
      end
    end
  end
end
