# frozen_string_literal: true

module Sld
  class Error < StandardError; end

  DEFAULT_LANG = "ja"

  def self.default_lang(env = ENV)
    lang = env["SLD_LANG"]
    lang.nil? || lang.empty? ? DEFAULT_LANG : lang
  end
end

require_relative "sld/frontmatter"
require_relative "sld/deck"
require_relative "sld/inline"
require_relative "sld/markdown"
require_relative "sld/assets"
require_relative "sld/renderer"
require_relative "sld/server"
require_relative "sld/pdf"
require_relative "sld/cli"
