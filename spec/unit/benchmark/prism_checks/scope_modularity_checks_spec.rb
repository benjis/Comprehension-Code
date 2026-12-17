# frozen_string_literal: true

require "prism"
require "spec_helper"

RSpec.describe ComprehensionCode::Benchmark::PrismChecks::ScopeModularityChecks do
  it "exposes all scope/modularity Prism and composite checks" do
    checks = described_class.checks
    expect(checks.size).to eq(5)
    expect(checks[%w[explicit_self_vs_implicit_receiver
                     b]].call(Prism.parse("def f; code; formatted_price; end")).status)
      .to eq("style_fail")
    expect(checks[%w[explicit_self_vs_implicit_receiver
                     b]].call(Prism.parse("def f; self.code; self.formatted_price; end")).status)
      .to eq("pass")
    expect(checks[%w[named_match_data_and_english_globals_vs_perl_magic_vars b]].call(Prism.parse("[$1, $2]")).status)
      .to eq("pass")
  end
end
