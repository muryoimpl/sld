# frozen_string_literal: true

module Sld
  # Marp-style image options written in the alt text, e.g. ![w:400](a.png)
  # or ![bg right:40%](a.png). alt and src arrive already HTML-escaped.
  class Image
    LENGTH = /\A\d+(\.\d+)?(px|%|em|rem|vw|vh)?\z/
    PERCENT = /\A\d+(\.\d+)?%\z/
    BACKGROUND_SIZES = { "cover" => "cover", "contain" => "contain", "fit" => "contain", "auto" => "auto" }.freeze
    CONTENT_TYPES = {
      ".png" => "image/png", ".jpg" => "image/jpeg", ".jpeg" => "image/jpeg", ".gif" => "image/gif",
      ".svg" => "image/svg+xml", ".webp" => "image/webp"
    }.freeze

    attr_reader :alt, :split

    def initialize(alt, src)
      @src = src
      @styles = []
      @center = false
      @split = nil
      @background_size = "cover"
      tokens = alt.split
      @background = tokens.include?("bg")
      @alt = tokens.reject { |token| option?(token) }.join(" ")
    end

    def background?
      @background
    end

    def to_html
      klass = @center ? %( class="center") : ""
      style = @styles.empty? ? "" : %( style="#{@styles.join(';')}")
      %(<img#{klass} src="#{@src}" alt="#{@alt}"#{style}>)
    end

    def background_html
      %(<div style="background-image:url('#{css_url}');background-size:#{@background_size}"></div>)
    end

    private

    def option?(token)
      return true if token == "bg" && @background
      return size_option?(token) unless @background

      background_option?(token)
    end

    def size_option?(token)
      name, value = token.split(":", 2)
      if %w[w width].include?(name) && value&.match?(LENGTH)
        @styles << "width:#{length(value)}"
      elsif %w[h height].include?(name) && value&.match?(LENGTH)
        @styles << "height:#{length(value)}"
      elsif token == "center"
        @center = true
      else
        return false
      end
      true
    end

    def background_option?(token)
      if BACKGROUND_SIZES.key?(token)
        @background_size = BACKGROUND_SIZES[token]
      elsif token.match?(PERCENT)
        @background_size = token
      else
        return split_option?(token)
      end
      true
    end

    def split_option?(token)
      side, width = token.split(":", 2)
      return false unless %w[left right].include?(side)
      return false unless width.nil? || width.match?(PERCENT)

      @split ||= [side, width || "50%"]
      true
    end

    def length(value)
      value.match?(/\d\z/) ? "#{value}px" : value
    end

    def css_url
      @src.gsub("&#39;", "%27").gsub("(", "%28").gsub(")", "%29")
    end
  end
end
