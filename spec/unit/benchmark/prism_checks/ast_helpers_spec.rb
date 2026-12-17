# frozen_string_literal: true

require "prism"
require "spec_helper"

RSpec.describe ComprehensionCode::Benchmark::PrismChecks::AstHelpers do
  it "finds matching AST nodes, extracts call names, and builds GradeResult" do
    parsed = Prism.parse("users.select(&:active?).map(&:email)")
    calls = described_class.find_all(parsed, Prism::CallNode)
    expect(calls.size).to eq(3)
    expect(described_class.call_names(parsed)).to include(:select, :map)
    expect(described_class.grade(true, "unused").status).to eq("pass")
    expect(described_class.grade(false, "bad").status).to eq("style_fail")
  end
end
