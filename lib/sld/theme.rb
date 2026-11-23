# frozen_string_literal: true

module Sld
  class Theme
    CUSTOM = "custom"

    attr_reader :name, :css, :path

    def initialize(name, css, path = nil)
      @name = name
      @css = css
      @path = path
    end

    # SLD_THEME paths are relative to the current directory and frontmatter
    # paths are relative to the deck, like the other paths each one sits beside.
    def self.resolve(deck, env = ENV)
      [[env["SLD_THEME"].to_s, nil], [deck.meta["theme"].to_s, deck.dir]].each do |value, base|
        theme = lookup(value, base)
        return theme if theme
      end
      builtin(DEFAULT_THEME)
    end

    def self.lookup(value, base)
      return builtin(value) if Assets::BUILTIN_THEMES.key?(value)
      return nil unless value.end_with?(".css")

      path = base ? File.expand_path(value, base) : File.expand_path(value)
      raise Error, "Theme file not found: #{value}" unless File.file?(path)

      new(CUSTOM, File.read(path), path)
    end

    def self.builtin(name)
      new(name, Assets::BUILTIN_THEMES[name])
    end
  end
end
