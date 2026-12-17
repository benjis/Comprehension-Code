# frozen_string_literal: true

require "prism"
require "spec_helper"

RSpec.describe ComprehensionCode::Benchmark::PrismChecks::FunctionalChecks do
  it "exposes all functional/block Prism and composite checks and evaluates Ruby 3.4 it and pattern matching" do
    checks = described_class.checks
    expect(checks.size).to eq(12)
    expect(checks[%w[anonymous_block_params_vs_named_params a]].call(Prism.parse("items.sum { it.price }")).status)
      .to eq("pass")
    expect(checks[%w[anonymous_block_params_vs_named_params a]].call(Prism.parse("items.sum { |x| x.price }")).status)
      .to eq("style_fail")
    expect(checks[%w[pattern_matching_vs_imperative_destructuring
                     a]].call(Prism.parse("case p; in { a: }; end")).status)
      .to eq("pass")
  end
end
