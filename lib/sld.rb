# frozen_string_literal: true

module Sld
  class Error < StandardError; end

  DEFAULT_LANG = "ja"
  DEFAULT_THEME = "default"

  def self.default_lang(env = ENV)
    env_or(env, "SLD_LANG", DEFAULT_LANG)
  end

  def self.env_or(env, key, fallback)
    value = env[key]
    value.nil? || value.empty? ? fallback : value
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
