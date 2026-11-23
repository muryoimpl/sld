# frozen_string_literal: true

require "tmpdir"
require "fileutils"
require_relative "../script/embed_assets"

RSpec.describe EmbedAssets do
  def make_assets(dir, themes: { "default" => ":root {}\n" })
    EmbedAssets::FILES.each_value do |name|
      FileUtils.mkdir_p(File.dirname(File.join(dir, name)))
      File.write(File.join(dir, name), "/* #{name} */\n")
    end
    Dir.mkdir(File.join(dir, "themes"))
    themes.each { |name, css| File.write(File.join(dir, "themes", "#{name}.css"), css) }
  end

  def load_generated(source)
    Dir.mktmpdir do |out|
      path = File.join(out, "embedded.rb")
      File.write(path, source)
      mod = Module.new
      mod.module_eval(File.read(path), path)
      mod::Sld::Assets
    end
  end

  describe ".generate" do
    it "embeds each asset file as a raw heredoc constant" do
      Dir.mktmpdir do |dir|
        make_assets(dir)
        File.write(File.join(dir, "present.js"), %(var s = "\#{x}" + '\\n';\n))
        assets = load_generated(described_class.generate(dir))
        expect(assets::PRESENT_JS).to eq(%(var s = "\#{x}" + '\\n';\n))
        expect(assets::BASE_CSS).to eq("/* base.css */\n")
        expect(assets::HIGHLIGHT_JS).to eq("/* vendor/highlight.min.js */\n")
        expect(assets::HIGHLIGHT_INIT_JS).to eq("/* highlight_init.js */\n")
      end
    end

    it "embeds every theme in assets/themes keyed by its file name" do
      Dir.mktmpdir do |dir|
        make_assets(dir, themes: { "github-dark" => "/* gd */\n", "default" => "/* d */\n" })
        assets = load_generated(described_class.generate(dir))
        expect(assets::BUILTIN_THEMES).to eq({ "default" => "/* d */\n", "github-dark" => "/* gd */\n" })
        expect(assets::BUILTIN_THEMES.keys).to eq(%w[default github-dark])
      end
    end

    it "rejects theme file names that cannot be used as theme names" do
      Dir.mktmpdir do |dir|
        make_assets(dir, themes: { "My Theme" => ":root {}\n" })
        expect { described_class.generate(dir) }.to raise_error(ArgumentError, /My Theme/)
      end
    end

    it "fails when an asset contains the heredoc terminator" do
      Dir.mktmpdir do |dir|
        make_assets(dir)
        File.write(File.join(dir, "base.css"), "#{EmbedAssets::TERMINATOR}\n")
        expect { described_class.generate(dir) }.to raise_error(ArgumentError, /base.css/)
      end
    end
  end

  describe ".write" do
    def with_assets
      Dir.mktmpdir do |dir|
        make_assets(dir)
        yield dir, File.join(dir, "embedded.rb")
      end
    end

    it "writes the generated source" do
      with_assets do |dir, output|
        described_class.write(dir, output)
        expect(File.read(output)).to eq(described_class.generate(dir))
      end
    end

    it "does not rewrite an up-to-date file" do
      with_assets do |dir, output|
        described_class.write(dir, output)
        File.utime(Time.at(0), Time.at(0), output)
        described_class.write(dir, output)
        expect(File.mtime(output)).to eq(Time.at(0))
      end
    end
  end
end
