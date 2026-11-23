# frozen_string_literal: true

RSpec.describe Sld do
  describe ".default_lang" do
    it "uses SLD_LANG" do
      expect(described_class.default_lang({ "SLD_LANG" => "en" })).to eq("en")
    end

    it "falls back to ja when SLD_LANG is unset or empty" do
      expect(described_class.default_lang({})).to eq("ja")
      expect(described_class.default_lang({ "SLD_LANG" => "" })).to eq("ja")
    end
  end
end
