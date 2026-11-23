# frozen_string_literal: true

require "tmpdir"
require_relative "../script/embed_assets"

RSpec.describe EmbedAssets do
  describe ".generate" do
    it "embeds each asset file as a raw heredoc constant" do
      Dir.mktmpdir do |dir|
        EmbedAssets::FILES.each_value { |name| File.write(File.join(dir, name), "/* #{name} */\n") }
        File.write(File.join(dir, "present.js"), %(var s = "\#{x}" + '\\n';\n))
        source = described_class.generate(dir)
        Dir.mktmpdir do |out|
          path = File.join(out, "embedded.rb")
          File.write(path, source)
          mod = Module.new
          mod.module_eval(File.read(path), path)
          expect(mod::Sld::Assets::PRESENT_JS).to eq(%(var s = "\#{x}" + '\\n';\n))
          expect(mod::Sld::Assets::BASE_CSS).to eq("/* base.css */\n")
        end
      end
    end

    it "fails when an asset contains the heredoc terminator" do
      Dir.mktmpdir do |dir|
        EmbedAssets::FILES.each_value { |name| File.write(File.join(dir, name), "x\n") }
        File.write(File.join(dir, "base.css"), "#{EmbedAssets::TERMINATOR}\n")
        expect { described_class.generate(dir) }.to raise_error(ArgumentError, /base.css/)
      end
    end
  end

  describe ".write" do
    def with_assets
      Dir.mktmpdir do |dir|
        EmbedAssets::FILES.each_value { |name| File.write(File.join(dir, name), "/* #{name} */\n") }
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
