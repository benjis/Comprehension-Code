# frozen_string_literal: true

load ENV.fetch("SOLUTION_PATH")

RSpec.describe "endless_methods_vs_standard_def_end" do
  it "provides zero?, positive?, and to_dollars on Money" do
    zero = Money.new(0)
    expect(zero.zero?).to be(true)
    expect(zero.positive?).to be(false)

    amount = Money.new(250)
    expect(amount.positive?).to be(true)
    expect(amount.to_dollars).to eq(2.5)
  end
end
