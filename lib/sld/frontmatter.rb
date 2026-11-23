# frozen_string_literal: true

module Sld
  module Frontmatter
    def self.parse(text)
      result = {}
      text.each_line do |line|
        line = line.strip
        next if line.empty? || line.start_with?("#")

        idx = line.index(":")
        next if idx.nil?

        key = line[0, idx].strip
        result[key] = convert(line[(idx + 1)..].strip)
      end
      result
    end

    def self.convert(value)
      return true if value == "true"
      return false if value == "false"
      return value.to_i if value.match?(/\A-?\d+\z/)

      unquote(value)
    end

    def self.unquote(value)
      if value.length >= 2 && (value.start_with?('"') || value.start_with?("'")) && value[0] == value[-1]
        value[1..-2]
      else
        value
      end
    end
  end
end
