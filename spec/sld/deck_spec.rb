# frozen_string_literal: true

RSpec.describe Sld::Deck do
  describe ".parse" do
    it "treats text without separators as a single slide" do
      deck = described_class.parse("# Title\n")
      expect(deck.slides).to eq(["# Title\n"])
      expect(deck.meta).to eq({})
    end

    it "splits slides on --- lines" do
      deck = described_class.parse("# A\n\n---\n\n# B\n")
      expect(deck.slides).to eq(["# A\n\n", "\n# B\n"])
    end

    it "extracts frontmatter at the beginning" do
      deck = described_class.parse("---\ntitle: T\n---\n# A\n---\n# B\n")
      expect(deck.meta).to eq({ "title" => "T" })
      expect(deck.slides).to eq(["# A\n", "# B\n"])
    end

    it "ignores --- inside fenced code" do
      deck = described_class.parse("```\n---\n```\n---\n# B\n")
      expect(deck.slides).to eq(["```\n---\n```\n", "# B\n"])
    end

    it "drops empty slides" do
      deck = described_class.parse("# A\n---\n\n---\n# B\n---\n")
      expect(deck.slides).to eq(["# A\n", "# B\n"])
    end

    it "normalizes CRLF" do
      deck = described_class.parse("# A\r\n---\r\n# B\r\n")
      expect(deck.slides).to eq(["# A\n", "# B\n"])
    end
  end
end
