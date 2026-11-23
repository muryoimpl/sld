# frozen_string_literal: true

module Sld
  class Deck
    SEPARATOR = "---"

    attr_reader :meta, :slides

    def initialize(meta, slides)
      @meta = meta
      @slides = slides
    end

    def self.parse(text)
      lines = text.gsub("\r\n", "\n").lines
      meta = {}
      if !lines.empty? && lines[0].strip == SEPARATOR
        close = find_frontmatter_end(lines)
        if close
          meta = Frontmatter.parse(lines[1...close].join)
          lines = lines[(close + 1)..]
        end
      end
      new(meta, split(lines))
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
