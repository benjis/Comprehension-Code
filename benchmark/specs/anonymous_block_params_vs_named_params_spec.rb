# frozen_string_literal: true

load ENV.fetch("SOLUTION_PATH")

RSpec.describe "anonymous_block_params_vs_named_params" do
  let(:item_struct) { Struct.new(:price_cents, :quantity) }

  it "returns total cents across line items and 0 for empty array" do
    items = [item_struct.new(100, 2), item_struct.new(50, 3)]
    expect(CartCalculator.total_cents(items)).to eq(350)
    expect(CartCalculator.total_cents([])).to eq(0)
  end
end
