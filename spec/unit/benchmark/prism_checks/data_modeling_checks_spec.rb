# frozen_string_literal: true

require "prism"
require "spec_helper"

RSpec.describe ComprehensionCode::Benchmark::PrismChecks::DataModelingChecks do
  it "exposes all data-modeling Prism checks and distinguishes Data.define, keywords, and bang mutators" do
    checks = described_class.checks
    expect(checks.size).to eq(6)
    expect(checks[%w[struct_and_data_vs_explicit_classes a]].call(Prism.parse("C = Data.define(:x)")).status)
      .to eq("pass")
    expect(checks[%w[keyword_arguments_vs_positional_defaults a]].call(Prism.parse("def f(a:, b: 1); end")).status)
      .to eq("pass")
    expect(checks[%w[immutable_transformations_vs_in_place_mutation b]].call(Prism.parse("a.map!(&:strip)")).status)
      .to eq("pass")
  end
end
