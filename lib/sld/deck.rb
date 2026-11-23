# frozen_string_literal: true

module Sld
  class Deck
    SEPARATOR = "---"

    attr_reader :meta, :slides, :dir

    def initialize(meta, slides, dir = nil)
      @meta = meta
      @slides = slides
      @dir = dir
    end

    def self.load(path)
      parse(File.read(path), dir: File.dirname(File.expand_path(path)))
    end

    def self.parse(text, dir: nil)
      lines = text.gsub("\r\n", "\n").lines
      meta = {}
      if !lines.empty? && lines[0].strip == SEPARATOR
        close = find_frontmatter_end(lines)
        if close
          meta = Frontmatter.parse(lines[1...close].join)
          lines = lines[(close + 1)..]
        end
      end
      new(meta, split(lines), dir)
    end

    def self.find_frontmatter_end(lines)
      i = 1
      while i < lines.length
        return i if lines[i].strip == SEPARATOR

        i += 1
      end
      nil
    end

    def self.split(lines)
      slides = []
      current = +""
      in_fence = false
      lines.each do |line|
        in_fence = !in_fence if line.lstrip.start_with?("```", "~~~")
        if !in_fence && line.strip == SEPARATOR
          slides << current
          current = +""
        else
          current << line
        end
      end
      slides << current
      slides.reject { |s| s.strip.empty? }
    end
  end
end
