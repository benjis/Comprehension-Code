# frozen_string_literal: true

require "prism"
require "spec_helper"

RSpec.describe ComprehensionCode::Benchmark::PrismChecks::ErrorHandlingChecks do
  it "exposes all error-handling Prism and composite checks" do
    checks = described_class.checks
    expect(checks.size).to eq(7)
    expect(checks[%w[double_negation_vs_explicit_boolean_check a]].call(Prism.parse("!!x")).status).to eq("pass")
    expect(checks[%w[safe_navigation_chains_vs_explicit_nil_checks
                     a]].call(Prism.parse("a&.b&.c")).status).to eq("pass")
    expect(checks[%w[hash_fetch_vs_bracket_access a]].call(Prism.parse("h.fetch(:a)")).status).to eq("pass")
    expect(checks[%w[inline_rescue_modifier_vs_explicit_rescue_block b]].call(Prism.parse("foo rescue nil")).status)
      .to eq("pass")
  end
end
