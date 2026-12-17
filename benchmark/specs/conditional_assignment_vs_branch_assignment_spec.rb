# frozen_string_literal: true

load ENV.fetch("SOLUTION_PATH")

RSpec.describe "conditional_assignment_vs_branch_assignment" do
  let(:account_struct) { Struct.new(:annual_spend) }

  it "returns enterprise or standard tier label" do
    expect(TierLabeler.account_label(account_struct.new(50_000))).to eq("tier:enterprise")
    expect(TierLabeler.account_label(account_struct.new(10_000))).to eq("tier:standard")
  end
end
