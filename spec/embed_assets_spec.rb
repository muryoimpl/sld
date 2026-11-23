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

  it "keeps lib/sld/embedded_assets.rb in sync with assets/" do
    expect(File.read(EmbedAssets::OUTPUT)).to eq(described_class.generate(EmbedAssets::ASSETS_DIR)),
                                              "run `ruby script/embed_assets.rb` after editing assets/"
  end
end
