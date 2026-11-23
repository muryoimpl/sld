# frozen_string_literal: true

module Sld
  class Markdown
    HEADING = /\A(\#{1,6})\s+(.*)\z/
    LIST_ITEM = /\A(\s*)([-*+]|\d+[.)])\s+(.*)\z/
    FENCE = /\A\s*(```|~~~)\s*(\S*)/
    TABLE_SEPARATOR = /\A\s*\|?\s*:?-+:?\s*(\|\s*:?-+:?\s*)*\|?\s*\z/

    Item = Struct.new(:indent, :marker, :lines)

    def self.render(text)
      new(text).render
    end

    attr_reader :notes

    def initialize(text)
      @lines = text.gsub("\r\n", "\n").split("\n")
      @pos = 0
      @notes = []
    end

    def render
      out = +""
      out << block(@lines[@pos]) while @pos < @lines.length
      out
    end

    private

    def block(line)
      if line.strip.empty? || line.lstrip.start_with?("<!--")
        skip_blank_or_comment(line)
      elsif (m = FENCE.match(line))
        code_block(m[1], m[2])
      elsif line.lstrip.start_with?(">")
        blockquote
      else
        text_block(line)
      end
    end

    def text_block(line)
      return table if table_start?

      m = HEADING.match(line)
      return heading(m[1].length, m[2]) if m
      return list if LIST_ITEM.match?(line)

      paragraph
    end

    def skip_blank_or_comment(line)
      if line.strip.empty?
        @pos += 1
      else
        skip_comment
      end
      ""
    end

    def heading(level, text)
      @pos += 1
      "<h#{level}>#{Inline.render(text.strip)}</h#{level}>\n"
    end

    def paragraph
      buf = []
      while @pos < @lines.length && !@lines[@pos].strip.empty? && !block_start?(@lines[@pos])
        buf << Inline.render(@lines[@pos].strip)
        @pos += 1
      end
      "<p>#{buf.join("<br>\n")}</p>\n"
    end

    def block_start?(line)
      HEADING.match?(line) || LIST_ITEM.match?(line) || FENCE.match?(line) ||
        line.lstrip.start_with?(">", "<!--") || table_start?
    end

    def skip_comment
      start = @pos
      @pos += 1 until @pos >= @lines.length || @lines[@pos].include?("-->")
      note = Note.from_comment(@lines[start..@pos].to_a.join("\n"))
      @pos += 1
      @notes << note unless note.empty?
    end

    def code_block(fence, lang)
      @pos += 1
      buf = []
      while @pos < @lines.length && !@lines[@pos].strip.start_with?(fence)
        buf << Inline.escape(@lines[@pos])
        @pos += 1
      end
      @pos += 1
      attr = lang.empty? ? "" : %( class="language-#{Inline.escape(lang)}")
      "<pre><code#{attr}>#{buf.join("\n")}</code></pre>\n"
    end

    def blockquote
      buf = []
      while @pos < @lines.length && @lines[@pos].lstrip.start_with?(">")
        buf << @lines[@pos].lstrip.delete_prefix(">").delete_prefix(" ")
        @pos += 1
      end
      "<blockquote>\n#{Markdown.render(buf.join("\n"))}</blockquote>\n"
    end

    def table_start?
      @pos + 1 < @lines.length && @lines[@pos].include?("|") && TABLE_SEPARATOR.match?(@lines[@pos + 1])
    end

    def table
      header = split_row(@lines[@pos])
      aligns = split_row(@lines[@pos + 1]).map { |c| alignment(c) }
      @pos += 2
      html = "<table>\n<thead>\n#{table_row(header, aligns, 'th')}</thead>\n<tbody>\n"
      while @pos < @lines.length && @lines[@pos].include?("|")
        html << table_row(split_row(@lines[@pos]), aligns, "td")
        @pos += 1
      end
      html << "</tbody>\n</table>\n"
    end

    def split_row(line)
      row = line.strip
      row = row.delete_prefix("|").delete_suffix("|")
      row.split("|", -1).map(&:strip)
    end

    def alignment(cell)
      left = cell.start_with?(":")
      right = cell.end_with?(":")
      return "center" if left && right
      return "left" if left
      return "right" if right

      nil
    end

    def table_row(cells, aligns, tag)
      html = +"<tr>"
      cells.each_with_index do |cell, i|
        style = aligns[i] ? %( style="text-align:#{aligns[i]}") : ""
        html << "<#{tag}#{style}>#{Inline.render(cell)}</#{tag}>"
      end
      html << "</tr>\n"
    end

    def list
      items = collect_list_items
      html = +""
      i = 0
      while i < items.length
        part, i = build_list(items, i)
        html << part
      end
      html
    end

    def collect_list_items
      items = []
      while @pos < @lines.length
        line = @lines[@pos]
        if (m = LIST_ITEM.match(line))
          items << Item.new(m[1].length, m[2], [m[3]])
        elsif line.strip.empty?
          break unless next_nonblank_is_list_item?
        elsif line.start_with?(" ", "\t")
          items.last.lines << line.strip
        else
          break
        end
        @pos += 1
      end
      items
    end

    def next_nonblank_is_list_item?
      i = @pos + 1
      i += 1 while i < @lines.length && @lines[i].strip.empty?
      i < @lines.length && LIST_ITEM.match?(@lines[i])
    end

    def build_list(items, start)
      first = items[start]
      tag = ordered?(first.marker) ? "ol" : "ul"
      html = "<#{tag}>\n"
      i = start
      while same_list?(items[i], first)
        item_html, i = build_list_item(items, i)
        html << item_html
      end
      html << "</#{tag}>\n"
      [html, i]
    end

    def same_list?(item, first)
      return false if item.nil? || item.indent < first.indent

      item.indent > first.indent || marker_kind(item.marker) == marker_kind(first.marker)
    end

    def build_list_item(items, index)
      item = items[index]
      html = list_item_open(item.marker) + item.lines.map { |l| Inline.render(l) }.join("<br>\n")
      i = index + 1
      if i < items.length && items[i].indent > item.indent
        nested, i = build_list(items, i)
        html << "\n" << nested
      end
      ["#{html}</li>\n", i]
    end

    # CommonMark starts a new list when the bullet character or the
    # ordered delimiter changes, which is what separates step-by-step lists.
    def marker_kind(marker)
      marker[-1]
    end

    def ordered?(marker)
      marker.match?(/\A\d/)
    end

    def list_item_open(marker)
      marker == "*" || marker.end_with?(")") ? %(<li class="fragment">) : "<li>"
    end
  end
end
