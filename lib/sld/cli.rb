# frozen_string_literal: true

module Sld
  class CLI
    USAGE = <<~TEXT
      Usage: sld <command> <deck.md> [options]

      Commands:
        new     Create a deck from a template
        build   Write a single HTML file
        serve   Start a local server with live reload
        pdf     Export a 16:9 PDF with headless Chrome
        version Show the version
        help    Show this message

      Options:
        -o, --output PATH   Output file (build / pdf)
        -p, --port PORT     Port for serve (default: 4567)
        --no-embed          Keep image paths instead of embedding the images (build)

      Environment:
        SLD_CHROME          Path to Chrome / Chromium used by pdf
        SLD_LANG            <html lang> that overrides the frontmatter
        SLD_THEME           Theme name or CSS file that overrides the frontmatter
    TEXT

    COMMANDS = %w[build serve pdf].freeze

    attr_reader :options

    def initialize(argv, out: $stdout, err: $stderr)
      @out = out
      @err = err
      @options = parse(argv)
    end

    def run
      command = @options[:command]
      info = info_command(command)
      return info if info

      return usage(@err, 1) if command.nil? || @options[:input].nil?
      return create if command == "new"

      run_deck_command(command)
    rescue Error => e
      fail_with(e.message)
    end

    private

    def parse(argv)
      opts = { command: nil, input: nil, output: nil, port: 4567, embed: true }
      args = argv.dup
      until args.empty?
        arg = args.shift
        case arg
        when "-o", "--output" then opts[:output] = args.shift
        when "-p", "--port" then opts[:port] = args.shift.to_i
        when "--no-embed" then opts[:embed] = false
        else
          if opts[:command].nil?
            opts[:command] = arg
          elsif opts[:input].nil?
            opts[:input] = arg
          end
        end
      end
      opts
    end

    def run_deck_command(command)
      return fail_with("Unknown command: #{command}") unless COMMANDS.include?(command)
      return fail_with("File not found: #{@options[:input]}") unless File.file?(@options[:input])

      dispatch(command)
    end

    def dispatch(command)
      case command
      when "build" then build
      when "serve" then serve
      else pdf
      end
    end

    def build
      output = @options[:output] || default_output(".html")
      deck = load_deck
      embedder = @options[:embed] ? ImageEmbedder.new(deck.dir) : nil
      File.write(output, Renderer.new(deck, embedder: embedder).render)
      embedder&.warnings&.each { |warning| @err.puts warning }
      @out.puts "Wrote #{output}"
      0
    end

    def create
      path = @options[:input]
      dir = File.dirname(path)
      return fail_with("File already exists: #{path}") if File.exist?(path)
      return fail_with("Directory not found: #{dir}") unless File.directory?(dir)

      File.write(path, TEMPLATE)
      @out.puts "Created #{path}"
      0
    end

    def serve
      Server.new(@options[:input], @options[:port], out: @out).start
      0
    end

    def pdf
      output = @options[:output] || default_output(".pdf")
      pages = Pdf.new(@options[:input], output).generate
      pages.each { |page| @err.puts "sld: warning: slide #{page} overflows the 16:9 frame" }
      @out.puts "Wrote #{output}"
      0
    end

    def load_deck
      Deck.load(@options[:input])
    end

    def default_output(ext)
      input = @options[:input]
      base = input.end_with?(".md") ? input[0...-3] : input
      base + ext
    end

    def info_command(command)
      return usage(@out, 0) if %w[help -h --help].include?(command)
      return version if %w[version -v --version].include?(command)

      nil
    end

    def version
      @out.puts "sld #{VERSION}"
      0
    end

    def usage(io, code)
      io.puts USAGE
      code
    end

    def fail_with(message)
      @err.puts "sld: #{message}"
      1
    end
  end
end
