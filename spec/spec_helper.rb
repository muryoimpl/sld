# frozen_string_literal: true

require_relative "../script/embed_assets"
EmbedAssets.write
require_relative "../lib/sld"

RSpec.configure do |config|
  config.expect_with :rspec do |expectations|
    expectations.include_chain_clauses_in_custom_matcher_descriptions = true
  end
  config.mock_with :rspec do |mocks|
    mocks.verify_partial_doubles = true
  end
  config.disable_monkey_patching!

  # SLD_THEME and SLD_LANG override the decks under test, so a developer's
  # shell settings must not leak into specs.
  config.around do |example|
    saved = ENV.to_h.slice("SLD_THEME", "SLD_LANG")
    saved.each_key { |key| ENV.delete(key) }
    example.run
  ensure
    ENV.update(saved)
  end
  config.order = :random
end
