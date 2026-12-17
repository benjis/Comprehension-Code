# frozen_string_literal: true

require "uri"

load ENV.fetch("SOLUTION_PATH")

RSpec.describe "inline_rescue_modifier_vs_explicit_rescue_block" do
  it "returns host for valid URI and nil for invalid URI" do
    expect(UrlParser.parse_host("https://example.com/a")).to eq("example.com")
    expect(UrlParser.parse_host("http://bad url")).to be_nil
  end
end
