# frozen_string_literal: true

require "prism"
require "spec_helper"

RSpec.describe ComprehensionCode::Benchmark::PrismChecks::ControlFlowChecks do
  it "exposes all control-flow Prism and composite checks and evaluates valid vs invalid ASTs" do
    checks = described_class.checks
    expect(checks.size).to eq(16)
    expect(checks[%w[unless_keyword a]].call(Prism.parse("if !u.active?; c.go; end")).status).to eq("pass")
    expect(checks[%w[unless_keyword a]].call(Prism.parse("unless u.active?; c.go; end")).status).to eq("style_fail")
    expect(checks[%w[case_dispatch_vs_if_elsif_comparisons a]].call(Prism.parse("if x == 1; end")).status)
      .to eq("style_fail")
    expect(checks[%w[compound_condition_extraction a]]
      .call(Prism.parse("return unless eligible?(user, order)")).status).to eq("pass")
  end
end
