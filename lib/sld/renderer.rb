# frozen_string_literal: true

module Sld
  class Renderer
    LEAD_PATTERN = %r{\A(\s*<h[1-6]>.*?</h[1-6]>\s*)+\z}m

    def initialize(deck, mode: :present, live_reload: false, base_href: nil, env: ENV)
      @deck = deck
      @env_lang = env["SLD_LANG"].to_s
      @theme = Theme.resolve(deck, env)
      @mode = mode
      @live_reload = live_reload
      @base_href = base_href
    end

    def render
      slides = slides_html
      <<~HTML
        <!DOCTYPE html>
        <html lang="#{Inline.escape(lang)}">
        <head>
        <meta charset="utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1">
        <title>#{Inline.escape(title)}</title>
        #{base_tag}<style>
        #{Assets::BASE_CSS}#{mode_css}#{@theme.css}</style>
        </head>
        <body class="sld-#{@mode} theme-#{@theme.name}">
        #{slides}#{scripts(slides)}</body>
        </html>
      HTML
    end

    private

    def meta_string(key, default)
      value = @deck.meta[key]
      value.nil? ? default : value.to_s
    end

    def lang
      return @env_lang unless @env_lang.empty?

      meta_string("lang", DEFAULT_LANG)
    end

    def title
      meta_string("title", "sld")
    end

    def paginate?
      print? || @deck.meta["paginate"] == true
    end

    def print?
      @mode == :print
    end

    def base_tag
      @base_href ? %(<base href="#{Inline.escape(@base_href)}">\n) : ""
    end

    def mode_css
      print? ? Assets::PRINT_CSS : Assets::PRESENT_CSS + Assets::PRESENTER_CSS
    end

    def slides_html
      total = @deck.slides.length
      html = +""
      @deck.slides.each_with_index do |source, i|
        markdown = Markdown.new(source)
        body = markdown.render
        klass = LEAD_PATTERN.match?(body) ? "slide lead" : "slide"
        html << %(<section class="#{klass}" data-index="#{i + 1}">\n#{body})
        html << %(<footer class="page-number">#{i + 1} / #{total}</footer>\n) if paginate?
        html << notes_html(markdown.notes)
        html << "</section>\n"
      end
      html
    end

    def notes_html(notes)
      return "" if print? || notes.empty?

      %(<aside class="notes">\n#{Markdown.render(notes.join("\n\n"))}</aside>\n)
    end

    def scripts(slides)
      html = +""
      if slides.include?('<code class="language-')
        html << script_tag(Assets::HIGHLIGHT_JS) << script_tag(Assets::HIGHLIGHT_INIT_JS)
      end
      return html if print?

      html << script_tag(Assets::PRESENT_JS) << script_tag(Assets::PRESENTER_JS)
      html << script_tag(Assets::LIVE_RELOAD_JS) if @live_reload
      html
    end

    # "</script" inside an inline script would end the element early.
    def script_tag(source)
      "<script>\n#{source.gsub('</script', '<\\/script')}</script>\n"
    end
  end
end
