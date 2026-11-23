# frozen_string_literal: true

RSpec.describe Sld::Frontmatter do
  describe ".parse" do
    it "returns an empty hash for empty text" do
      expect(described_class.parse("")).to eq({})
    end

    it "parses string values" do
      expect(described_class.parse("title: 発表タイトル\n")).to eq({ "title" => "発表タイトル" })
    end

    it "parses booleans and integers" do
      expect(described_class.parse("paginate: true\ndark: false\nsize: 42\n"))
        .to eq({ "paginate" => true, "dark" => false, "size" => 42 })
    end

    it "strips surrounding quotes" do
      expect(described_class.parse(%(title: "a: b"\nsub: 'c'\n))).to eq({ "title" => "a: b", "sub" => "c" })
    end

    it "ignores blank lines and comments" do
      expect(described_class.parse("# comment\n\ntheme: dark\n")).to eq({ "theme" => "dark" })
    end
  end
end
