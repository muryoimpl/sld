# frozen_string_literal: true

module Sld
  module Inline
    # Private-use characters keep code spans out of the emphasis/link passes.
    CODE_OPEN = ""
    CODE_CLOSE = ""

    def self.render(text)
      codes = []
      body = extract_code_spans(text, codes)
      body = format(escape(body))
      restore_code_spans(body, codes)
    end

    def self.escape(text)
      text.gsub("&", "&amp;").gsub("<", "&lt;").gsub(">", "&gt;").gsub('"', "&quot;").gsub("'", "&#39;")
    end

    def self.extract_code_spans(text, codes)
      out = +""
      pos = 0
      while pos < text.length
        open = text.index("`", pos)
        break if open.nil?

        close = text.index("`", open + 1)
        break if close.nil?

        out << text[pos...open]
        out << CODE_OPEN << codes.length.to_s << CODE_CLOSE
        codes << text[(open + 1)...close]
        pos = close + 1
      end
      out << text[pos..] if pos < text.length
      out
    end

    def self.restore_code_spans(text, codes)
      text.gsub(/(\d+)/) { "<code>#{escape(codes[::Regexp.last_match(1).to_i])}</code>" }
    end

    def self.format(text)
      text = text.gsub(/!\[([^\]]*)\]\(([^)\s]+)\)/) do
        %(<img src="#{::Regexp.last_match(2)}" alt="#{::Regexp.last_match(1)}">)
      end
      text = text.gsub(/\[([^\]]+)\]\(([^)\s]+)\)/) do
        %(<a href="#{::Regexp.last_match(2)}">#{::Regexp.last_match(1)}</a>)
      end
      text = text.gsub(/\*\*(\S(?:.*?\S)?)\*\*/) { "<strong>#{::Regexp.last_match(1)}</strong>" }
      text = text.gsub(/(?<!\w)__(\S(?:.*?\S)?)__(?!\w)/) { "<strong>#{::Regexp.last_match(1)}</strong>" }
      text = text.gsub(/\*(\S(?:.*?\S)?)\*/) { "<em>#{::Regexp.last_match(1)}</em>" }
      text = text.gsub(/(?<!\w)_(\S(?:.*?\S)?)_(?!\w)/) { "<em>#{::Regexp.last_match(1)}</em>" }
      text.gsub(/~~(\S(?:.*?\S)?)~~/) { "<del>#{::Regexp.last_match(1)}</del>" }
    end
  end
end
