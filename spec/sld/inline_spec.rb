# frozen_string_literal: true

RSpec.describe Sld::Inline do
  def render(text) = described_class.render(text)

  it "returns plain text as is" do
    expect(render("hello")).to eq("hello")
  end

  it "escapes HTML" do
    expect(render(%(<a href="x">&'))).to eq("&lt;a href=&quot;x&quot;&gt;&amp;&#39;")
  end

  it "renders code spans without further formatting" do
    expect(render("use `**a** <b>`")).to eq("use <code>**a** &lt;b&gt;</code>")
  end

  it "renders strong, em and del" do
    expect(render("**a** *b* __c__ _d_ ~~e~~"))
      .to eq("<strong>a</strong> <em>b</em> <strong>c</strong> <em>d</em> <del>e</del>")
  end

  it "does not treat underscores inside words as emphasis" do
    expect(render("snake_case_name")).to eq("snake_case_name")
  end

  it "renders links" do
    expect(render("[Ruby **site**](https://ruby-lang.org/?a=1&b=2)"))
      .to eq(%(<a href="https://ruby-lang.org/?a=1&amp;b=2">Ruby <strong>site</strong></a>))
  end

  it "renders images" do
    expect(render("![logo](img/logo.png)")).to eq(%(<img src="img/logo.png" alt="logo">))
  end

  it "applies image size options" do
    expect(render("![logo w:200](img/logo.png)"))
      .to eq(%(<img src="img/logo.png" alt="logo" style="width:200px">))
  end

  it "escapes image alt text and keeps options intact" do
    expect(render("![<b> h:100](a.png)")).to eq(%(<img src="a.png" alt="&lt;b&gt;" style="height:100px">))
  end

  it "renders strong containing code" do
    expect(render("**`x`**")).to eq("<strong><code>x</code></strong>")
  end
end
