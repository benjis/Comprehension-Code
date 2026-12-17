# frozen_string_literal: true

load ENV.fetch("SOLUTION_PATH")

RSpec.describe "extend_self_vs_module_function" do
  it "computes rounded sales tax directly on TaxCalculator" do
    expect(TaxCalculator.sales_tax(100, 0.1)).to eq(10.0)
    expect(TaxCalculator.sales_tax(19.99, 0.0825)).to eq(1.65)
  end
end
