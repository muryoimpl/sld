# frozen_string_literal: true

require_relative "sld/version"

module Sld
  class Error < StandardError; end

  DEFAULT_LANG = "ja"
  DEFAULT_THEME = "default"
end

require_relative "sld/frontmatter"
require_relative "sld/deck"
require_relative "sld/image"
require_relative "sld/image_embedder"
require_relative "sld/inline"
require_relative "sld/note"
require_relative "sld/table"
require_relative "sld/markdown"
require_relative "sld/embedded_assets"
require_relative "sld/template"
require_relative "sld/theme"
require_relative "sld/renderer"
require_relative "sld/server"
require_relative "sld/pdf"
require_relative "sld/cli"
