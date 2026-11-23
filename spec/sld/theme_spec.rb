# frozen_string_literal: true

require "tmpdir"

RSpec.describe Sld::Theme do
  def deck(theme: nil, dir: nil)
    frontmatter = theme ? "---\ntheme: #{theme}\n---\n" : ""
    Sld::Deck.parse("#{frontmatter}# A\n", dir: dir)
  end

  describe ".resolve" do
    it "uses the default theme when nothing is specified" do
      theme = described_class.resolve(deck, {})
      expect(theme.name).to eq("default")
      expect(theme.css).to eq(Sld::Assets::BUILTIN_THEMES["default"])
      expect(theme.path).to be_nil
    end

    it "uses a built-in theme from frontmatter" do
      expect(described_class.resolve(deck(theme: "dark"), {}).name).to eq("dark")
    end

    it "provides the built-in themes" do
      expect(Sld::Assets::BUILTIN_THEMES.keys).to include("default", "dark", "github", "github-dark")
    end

    it "defines every highlight color in each built-in theme" do
      variables = %w[keyword string number comment title type variable meta].map { |name| "--hl-#{name}:" }
      Sld::Assets::BUILTIN_THEMES.each do |name, css|
        expect(variables.reject { |v| css.include?(v) }).to eq([]), "#{name} is missing highlight colors"
      end
    end

    it "uses the github and github-dark themes" do
      expect(described_class.resolve(deck(theme: "github"), {}).name).to eq("github")
      expect(described_class.resolve(deck, { "SLD_THEME" => "github-dark" }).name).to eq("github-dark")
    end

    it "prefers SLD_THEME over frontmatter" do
      expect(described_class.resolve(deck(theme: "default"), { "SLD_THEME" => "dark" }).name).to eq("dark")
    end

    it "ignores unknown names and empty values" do
      expect(described_class.resolve(deck(theme: "dark"), { "SLD_THEME" => "nope" }).name).to eq("dark")
      expect(described_class.resolve(deck(theme: "nope"), { "SLD_THEME" => "" }).name).to eq("default")
    end

    it "loads a CSS file relative to the deck directory" do
      Dir.mktmpdir do |dir|
        File.write(File.join(dir, "my.css"), ":root { --bg: #000; }\n")
        theme = described_class.resolve(deck(theme: "./my.css", dir: dir), {})
        expect(theme.name).to eq("custom")
        expect(theme.css).to eq(":root { --bg: #000; }\n")
        expect(theme.path).to eq(File.join(dir, "my.css"))
      end
    end

    it "loads a CSS file from SLD_THEME relative to the current directory" do
      Dir.mktmpdir do |dir|
        File.write(File.join(dir, "env.css"), "/* env */\n")
        Dir.chdir(dir) do
          theme = described_class.resolve(deck(theme: "dark"), { "SLD_THEME" => "env.css" })
          expect(theme.css).to eq("/* env */\n")
        end
      end
    end

    it "fails when a CSS file does not exist" do
      expect { described_class.resolve(deck(theme: "missing.css", dir: "/nonexistent"), {}) }
        .to raise_error(Sld::Error, /Theme file not found: missing.css/)
    end
  end
end
