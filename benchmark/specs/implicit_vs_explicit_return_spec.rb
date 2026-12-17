# frozen_string_literal: true

load ENV.fetch("SOLUTION_PATH")

RSpec.describe "implicit_vs_explicit_return" do
  it "computes discounted total accurately" do
    expect(Pricing.discounted_total(100, 0.2)).to eq(80.0)
    expect(Pricing.discounted_total(50, 0)).to eq(50)
  end
end
