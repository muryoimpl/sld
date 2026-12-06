# frozen_string_literal: true

RSpec.describe "Sld::TEMPLATE" do
  let(:deck) { Sld::Deck.parse(Sld::TEMPLATE) }

  it "has frontmatter with a title, theme and page numbers" do
    expect(deck.meta).to include("title" => "My Talk", "theme" => "default", "paginate" => true)
  end

  it "has several sample slides" do
    expect(deck.slides.length).to be >= 3
  end

  it "renders step-by-step items, a speaker note and highlighted code" do
    html = Sld::Renderer.new(deck, env: {}).render
    expect(html).to include('class="fragment"', '<aside class="notes">', '<code class="language-ruby">')
  end
end
