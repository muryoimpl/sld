# frozen_string_literal: true

require "socket"

module Sld
  class Server
    CONTENT_TYPES = {
      ".png" => "image/png", ".jpg" => "image/jpeg", ".jpeg" => "image/jpeg", ".gif" => "image/gif",
      ".svg" => "image/svg+xml", ".webp" => "image/webp", ".css" => "text/css", ".js" => "text/javascript",
      ".mp4" => "video/mp4", ".html" => "text/html; charset=utf-8", ".txt" => "text/plain; charset=utf-8"
    }.freeze
    REASONS = { 200 => "OK", 403 => "Forbidden", 404 => "Not Found", 500 => "Internal Server Error" }.freeze

    def initialize(path, port, out: $stdout)
      @path = path
      @root = File.expand_path(File.dirname(path))
      @port = port
      @out = out
    end

    def start
      server = TCPServer.new("127.0.0.1", @port)
      @out.puts "Serving #{@path} at http://localhost:#{@port}/ (Ctrl-C to stop)"
      @out.flush
      loop { serve_client(server.accept) }
    rescue Interrupt
      @out.puts "\nStopped."
    end

    def handle(request_path)
      path = decode(request_path.split("?", 2)[0])
      return [200, "text/html; charset=utf-8", render_deck] if ["/", "/index.html"].include?(path)
      return [200, "text/plain", change_token] if path == "/__mtime"

      static(path)
    end

    def response(status, type, body)
      "#{header(status, type, body.bytesize)}#{body}"
    end

    private

    def serve_client(client)
      request_line = client.gets.to_s
      while (line = client.gets)
        break if line.strip.empty?
      end
      status, type, body = safe_handle(request_line.split[1].to_s)
      client.write(header(status, type, body.bytesize))
      client.write(body)
    rescue StandardError => e
      @out.puts "sld: #{e.message}"
    ensure
      client.close
    end

    def safe_handle(path)
      handle(path)
    rescue StandardError => e
      [500, "text/plain", e.message]
    end

    def header(status, type, length)
      "HTTP/1.1 #{status} #{REASONS[status]}\r\nContent-Type: #{type}\r\nContent-Length: #{length}\r\n" \
        "Cache-Control: no-store\r\nConnection: close\r\n\r\n"
    end

    def render_deck
      Renderer.new(Deck.load(@path), live_reload: true).render
    end

    def change_token
      token = File.mtime(@path).to_f.to_s
      theme = Theme.resolve(Deck.load(@path))
      theme.path ? "#{token}-#{File.mtime(theme.path).to_f}" : token
    rescue Error
      token
    end

    def static(path)
      return [403, "text/plain", "Forbidden"] if path.split("/").include?("..")

      file = File.join(@root, path)
      return [404, "text/plain", "Not Found"] unless File.file?(file)

      type = CONTENT_TYPES[File.extname(file).downcase] || "application/octet-stream"
      [200, type, File.binread(file)]
    end

    def decode(path)
      path.gsub(/%([0-9A-Fa-f]{2})/) { ::Regexp.last_match(1).hex.chr }
    end
  end
end
