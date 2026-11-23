# frozen_string_literal: true

require "tmpdir"
require "fileutils"

RSpec.describe Sld::Server do
  let(:dir) { Dir.mktmpdir }
  let(:server) { described_class.new(File.join(dir, "deck.md"), 0) }

  before do
    File.write(File.join(dir, "deck.md"), "# Hello\n")
    Dir.mkdir(File.join(dir, "images"))
    File.write(File.join(dir, "images", "a.svg"), "<svg></svg>")
  end

  after { FileUtils.remove_entry(dir) }

  describe "#handle" do
    it "renders the deck with live reload at /" do
      status, type, body = server.handle("/")
      expect([status, type]).to eq([200, "text/html; charset=utf-8"])
      expect(body).to include("<h1>Hello</h1>").and include("__mtime")
    end

    it "ignores query strings" do
      expect(server.handle("/?x=1")[0]).to eq(200)
    end

    it "returns a change token that follows the markdown mtime" do
      token = server.handle("/__mtime")[2]
      File.utime(Time.at(1), Time.at(1), File.join(dir, "deck.md"))
      expect(server.handle("/__mtime")[2]).not_to eq(token)
    end

    it "changes the token when the theme CSS changes" do
      File.write(File.join(dir, "deck.md"), "---\ntheme: my.css\n---\n# Hello\n")
      File.write(File.join(dir, "my.css"), ":root {}\n")
      token = server.handle("/__mtime")[2]
      File.utime(Time.at(1), Time.at(1), File.join(dir, "my.css"))
      expect(server.handle("/__mtime")[2]).not_to eq(token)
    end

    it "renders a deck with a theme file next to it" do
      File.write(File.join(dir, "deck.md"), "---\ntheme: my.css\n---\n# Hello\n")
      File.write(File.join(dir, "my.css"), "/* mine */\n")
      expect(server.handle("/")[2]).to include("/* mine */")
    end

    it "serves static files next to the markdown" do
      expect(server.handle("/images/a.svg")).to eq([200, "image/svg+xml", "<svg></svg>"])
    end

    it "decodes percent-encoded paths" do
      File.write(File.join(dir, "images", "b c.png"), "x")
      expect(server.handle("/images/b%20c.png")[0..1]).to eq([200, "image/png"])
    end

    it "returns 404 for missing files" do
      expect(server.handle("/nope.png")[0]).to eq(404)
    end

    it "rejects path traversal" do
      expect(server.handle("/../deck.md")[0]).to eq(403)
      expect(server.handle("/images/%2e%2e/%2e%2e/etc/passwd")[0]).to eq(403)
    end
  end

  describe "#response" do
    it "builds an HTTP response" do
      expect(server.response(200, "text/plain", "hi"))
        .to eq("HTTP/1.1 200 OK\r\nContent-Type: text/plain\r\nContent-Length: 2\r\n" \
               "Cache-Control: no-store\r\nConnection: close\r\n\r\nhi")
    end
  end
end
