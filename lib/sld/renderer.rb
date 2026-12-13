# frozen_string_literal: true

module Sld
  class Renderer
    SLIDE_WIDTH = 1280
    LEAD_PATTERN = %r{\A(\s*<h[1-6]>.*?</h[1-6]>\s*)+\z}m

    def initialize(deck, mode: :present, live_reload: false, base_href: nil, env: ENV, embedder: nil) # rubocop:disable Metrics/ParameterLists
      @deck = deck
      @env_lang = env["SLD_LANG"].to_s
      @theme = Theme.resolve(deck, env)
      @mode = mode
      @live_reload = live_reload
      @base_href = base_href
      @embedder = embedder
    end

    def render
      slides = slides_html
      slides = @embedder.embed(slides) if @embedder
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
        <body class="#{body_class}">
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

    def body_class
      classes = ["sld-#{@mode}"]
      classes << "sld-dev" if @live_reload && !print?
      classes << "theme-#{@theme.name}"
      classes << "sld-no-fit" if @deck.meta["fit"] == false
      classes.join(" ")
    end

    def mode_css
      return Assets::PRINT_CSS if print?

      Assets::PRESENT_CSS + Assets::PRESENTER_CSS + Assets::OVERVIEW_CSS + Assets::OVERFLOW_CSS
    end

    def slides_html
      total = @deck.slides.length
      html = +""
      @deck.slides.each_with_index { |source, i| html << slide_html(source, i + 1, total) }
      html
    end

    def slide_html(source, number, total)
      markdown = Markdown.new(source)
      body = markdown.render
      html = section_open(body, markdown.backgrounds, number)
      html << background_layer(markdown.backgrounds) << body
      html << chrome_html(number, total) unless full_image?(body, markdown.backgrounds)
      html << notes_html(markdown.notes)
      html << "</section>\n"
    end

    def section_open(body, backgrounds, number)
      classes = ["slide"]
      classes << "lead" if LEAD_PATTERN.match?(body)
      split = backgrounds.map(&:split).compact.first
      style = ""
      if split
        classes << "bg-split-#{split[0]}"
        style = %( style="--bg-split:#{split_width(split[1])}px")
      end
      %(<section class="#{classes.join(' ')}" data-index="#{number}"#{style}>\n)
    end

    # CSS percentages in padding refer to the parent, not the 1280px slide.
    def split_width(percent)
      (SLIDE_WIDTH * percent.to_f / 100).round
    end

    def background_layer(backgrounds)
      return "" if backgrounds.empty?

      %(<div class="sld-bg">#{backgrounds.map(&:background_html).join}</div>\n)
    end

    def full_image?(body, backgrounds)
      !backgrounds.empty? && body.strip.empty?
    end

    def chrome_html(number, total)
      html = +""
      %w[header footer].each do |key|
        text = meta_string(key, "")
        html << %(<#{key} class="sld-#{key}">#{Inline.render(text)}</#{key}>\n) unless text.empty?
      end
      html << %(<footer class="page-number">#{number} / #{total}</footer>\n) if paginate?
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
      return html << script_tag(Assets::OVERFLOW_JS) if print?

      html << script_tag(Assets::PRESENT_JS) << script_tag(Assets::OVERFLOW_JS)
      html << script_tag(Assets::PRESENTER_JS) << script_tag(Assets::OVERVIEW_JS)
      html << script_tag(Assets::LIVE_RELOAD_JS) if @live_reload
      html
    end

    # "</script" inside an inline script would end the element early.
    def script_tag(source)
      "<script>\n#{source.gsub('</script', '<\\/script')}</script>\n"
    end
  end
end
