# frozen_string_literal: true

require "timeout"

load ENV.fetch("SOLUTION_PATH")

RSpec.describe "implicit_method_rescue_vs_explicit_begin_end" do
  it "returns rate from api and returns nil on Timeout::Error" do
    ok_api = Object.new
    ok_api.define_singleton_method(:get) { |_currency| 1.5 }

    slow_api = Object.new
    slow_api.define_singleton_method(:get) { |_currency| raise Timeout::Error, "timed out" }

    expect(RateFetcher.fetch_rate("USD", ok_api)).to eq(1.5)
    expect(RateFetcher.fetch_rate("USD", slow_api)).to be_nil
  end
end
