# frozen_string_literal: true

module Sld
  # Rewrites the image references that Image writes into slide HTML so that
  # `sld build` produces a single self-contained file.
  class ImageEmbedder
    ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    IMG_SRC = /(<img\b[^>]*?\ssrc=")([^"]*)(")/
    BACKGROUND_URL = /(background-image:url\(')([^']*)('\))/
    SCHEME = /\A[A-Za-z][A-Za-z0-9+.-]*:/
    ENTITIES = { "&lt;" => "<", "&gt;" => ">", "&quot;" => '"', "&#39;" => "'" }.freeze

    attr_reader :warnings

    # Hand-written because Spinel's base64 is a C package and Array#pack is not known to compile.
    def self.base64(bytes)
      out = +""
      size = bytes.bytesize
      i = 0
      while i < size
        count = size - i
        count = 3 if count > 3
        n = 0
        3.times { |k| n = (n << 8) | (k < count ? bytes.getbyte(i + k) : 0) }
        4.times { |k| out << (k <= count ? ALPHABET[(n >> (18 - (6 * k))) & 63] : "=") }
        i += 3
      end
      out
    end

    def initialize(dir)
      @dir = dir
      @cache = {}
      @warnings = []
    end

    def embed(html)
      html = html.gsub(IMG_SRC) { rewrite(::Regexp.last_match) }
      html.gsub(BACKGROUND_URL) { rewrite(::Regexp.last_match) }
    end

    private

    def rewrite(match)
      "#{match[1]}#{replace(match[2])}#{match[3]}"
    end

    def replace(src)
      return src if src.match?(SCHEME) || src.start_with?("//")

      @cache[src] = data_uri(src) || src unless @cache.key?(src)
      @cache[src]
    end

    def data_uri(src)
      path = unescape(src)
      file = local_file(path)
      if file.nil?
        @warnings << "Warning: image not found: #{path}"
      elsif (type = Image::CONTENT_TYPES[File.extname(file).downcase]).nil?
        @warnings << "Warning: unsupported image type: #{path}"
      else
        return "data:#{type};base64,#{self.class.base64(File.binread(file))}"
      end
      nil
    end

    # A NUL byte, or raw UTF-8 mixed with percent-encoded bytes, raises here; such a path
    # names no file. String#b / force_encoding are avoided because Spinel may lack them.
    def local_file(path)
      file = File.expand_path(decode(path.sub(/[?#].*\z/m, "")), @dir)
      File.file?(file) ? file : nil
    rescue ArgumentError, EncodingError
      nil
    end

    def unescape(text)
      ENTITIES.each { |entity, char| text = text.gsub(entity, char) }
      text.gsub("&amp;", "&")
    end

    def decode(path)
      path.gsub(/%([0-9A-Fa-f]{2})/) { ::Regexp.last_match(1).hex.chr }
    end
  end
end
