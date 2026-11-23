# frozen_string_literal: true

module Sld
  module Note
    def self.from_comment(comment)
      body = comment.sub("<!--", "")
      close = body.index("-->")
      dedent(close ? body[0...close] : body)
    end

    # Text on the "<!--" line has its indentation cut by the marker, so only
    # the following lines share an indentation that can be removed.
    def self.dedent(text)
      lines = text.split("\n", -1)
      first = lines.shift.to_s.strip
      rest = trim_blank_lines(remove_indent(lines))
      (first.empty? ? rest : [first] + rest).join("\n")
    end

    def self.remove_indent(lines)
      width = lines.reject { |l| l.strip.empty? }.map { |l| l.length - l.lstrip.length }.min || 0
      lines.map { |l| l[width..].to_s.rstrip }
    end

    def self.trim_blank_lines(lines)
      lines = lines.drop(1) while !lines.empty? && lines.first.empty?
      lines = lines[0...-1] while !lines.empty? && lines.last.empty?
      lines
    end
  end
end
