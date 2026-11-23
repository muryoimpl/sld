# frozen_string_literal: true

module Sld
  module Table
    def self.render(header, separator, rows)
      aligns = split_row(separator).map { |c| alignment(c) }
      html = "<table>\n<thead>\n#{row(split_row(header), aligns, 'th')}</thead>\n<tbody>\n"
      rows.each { |line| html << row(split_row(line), aligns, "td") }
      html << "</tbody>\n</table>\n"
    end

    def self.split_row(line)
      line.strip.delete_prefix("|").delete_suffix("|").split("|", -1).map(&:strip)
    end

    def self.alignment(cell)
      left = cell.start_with?(":")
      right = cell.end_with?(":")
      return "center" if left && right
      return "left" if left
      return "right" if right

      nil
    end

    def self.row(cells, aligns, tag)
      html = +"<tr>"
      cells.each_with_index do |cell, i|
        style = aligns[i] ? %( style="text-align:#{aligns[i]}") : ""
        html << "<#{tag}#{style}>#{Inline.render(cell)}</#{tag}>"
      end
      html << "</tr>\n"
    end
  end
end
