# frozen_string_literal: true

require "open3"

module Sld
  class Pdf
    CANDIDATES = %w[google-chrome-stable google-chrome chromium chromium-browser chrome].freeze
    MAC_CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"

    def initialize(input, output, env: ENV, executable: ->(path) { File.file?(path) && File.executable?(path) })
      @input = input
      @output = File.expand_path(output)
      @env = env
      @executable = executable
    end

    def generate
      chrome = find_chrome
      html_path = File.join(@env["TMPDIR"] || "/tmp", "sld-#{Process.pid}.html")
      File.write(html_path, print_html)
      begin
        pages = rendered_overflow_pages(chrome, html_path)
        ok = system(*command(chrome, html_path))
      ensure
        File.delete(html_path)
      end
      raise Error, "Chrome failed to generate #{@output}" unless ok && File.exist?(@output)

      pages
    end

    # Overflow needs a real layout, so it is read from the DOM Chrome renders.
    def self.overflow_pages(dom)
      match = dom.match(/data-sld-overflow="([\d,]*)"/)
      return [] unless match

      match[1].split(",").map(&:to_i)
    end

    def dump_command(chrome, html_path)
      [chrome, "--headless=new", "--disable-gpu", "--virtual-time-budget=5000", "--dump-dom", "file://#{html_path}"]
    end

    def find_chrome
      custom = @env["SLD_CHROME"]
      if custom && !custom.empty?
        return custom if @executable.call(custom)

        raise Error, "SLD_CHROME is not executable: #{custom}"
      end
      search_path || mac_chrome || raise(Error, "Chrome / Chromium not found. Set SLD_CHROME to its path.")
    end

    def command(chrome, html_path)
      [chrome, "--headless=new", "--disable-gpu", "--no-pdf-header-footer", "--virtual-time-budget=5000",
       "--print-to-pdf=#{@output}", "file://#{html_path}"]
    end

    def print_html
      deck = Deck.load(@input)
      base = "file://#{deck.dir}/".gsub(" ", "%20")
      Renderer.new(deck, mode: :print, base_href: base, env: @env).render
    end

    private

    def rendered_overflow_pages(chrome, html_path)
      dom, status = Open3.capture2(*dump_command(chrome, html_path))
      status.success? ? self.class.overflow_pages(dom) : []
    end

    def search_path
      dirs = (@env["PATH"] || "").split(":")
      CANDIDATES.each do |name|
        dirs.each do |dir|
          path = File.join(dir, name)
          return path if @executable.call(path)
        end
      end
      nil
    end

    def mac_chrome
      @executable.call(MAC_CHROME) ? MAC_CHROME : nil
    end
  end
end
