# frozen_string_literal: true

RSpec.describe Sld::Image do
  def image(alt, src = "a.png") = described_class.new(alt, src)

  describe "#to_html" do
    it "renders a plain image" do
      expect(image("logo").to_html).to eq(%(<img src="a.png" alt="logo">))
    end

    it "applies width and height" do
      expect(image("w:400 h:300").to_html).to eq(%(<img src="a.png" alt="" style="width:400px;height:300px">))
    end

    it "accepts long names and units" do
      expect(image("Logo width:50% height:10em").to_html)
        .to eq(%(<img src="a.png" alt="Logo" style="width:50%;height:10em">))
    end

    it "centers the image" do
      expect(image("chart center w:600").to_html)
        .to eq(%(<img class="center" src="a.png" alt="chart" style="width:600px">))
    end

    it "keeps invalid values in the alt text" do
      expect(image("w:big h:1;color:red").to_html).to eq(%(<img src="a.png" alt="w:big h:1;color:red">))
    end
  end

  describe "background" do
    it "is not a background without bg" do
      expect(image("w:400").background?).to be(false)
    end

    it "covers the slide by default" do
      bg = image("bg")
      expect(bg.background?).to be(true)
      expect(bg.background_html).to eq(%(<div style="background-image:url('a.png');background-size:cover"></div>))
    end

    it "accepts contain, fit, auto and a percentage" do
      expect(image("bg contain").background_html).to include("background-size:contain")
      expect(image("bg fit").background_html).to include("background-size:contain")
      expect(image("bg auto").background_html).to include("background-size:auto")
      expect(image("bg 50%").background_html).to include("background-size:50%")
    end

    it "splits the slide to the left or right" do
      expect(image("bg left").split).to eq(["left", "50%"])
      expect(image("bg right:40%").split).to eq(["right", "40%"])
      expect(image("bg").split).to be_nil
    end

    it "escapes characters that would end the CSS url" do
      expect(described_class.new("bg", "a&#39;(b).png").background_html)
        .to include("url('a%27%28b%29.png')")
    end
  end

  describe "CONTENT_TYPES" do
    it "maps image extensions to MIME types" do
      expect(described_class::CONTENT_TYPES).to eq(
        ".png" => "image/png", ".jpg" => "image/jpeg", ".jpeg" => "image/jpeg", ".gif" => "image/gif",
        ".svg" => "image/svg+xml", ".webp" => "image/webp"
      )
    end
  end
end
