# frozen_string_literal: true

load ENV.fetch("SOLUTION_PATH")

RSpec.describe "fail_fast_contracts_vs_defensive_guards" do
  let(:item_struct) { Struct.new(:price) }

  it "returns the discounted sum of item prices" do
    items = [item_struct.new(100), item_struct.new(50)]

    expect(DiscountCalculator.apply_discount(items, 0.2)).to be_within(0.001).of(120.0)
  end
end
