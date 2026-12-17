# frozen_string_literal: true

load ENV.fetch("SOLUTION_PATH")

RSpec.describe "ternary_vs_if_else_expression" do
  let(:order_struct) { Struct.new(:subtotal, :region) }

  it "returns 0 when subtotal is at least 100" do
    rate_table = Object.new
    order = order_struct.new(100, "AU")

    expect(ShippingCalculator.shipping_fee(order, rate_table)).to eq(0)
  end

  it "returns standard_rate for order region when subtotal is below 100" do
    rate_table = Object.new
    rate_table.define_singleton_method(:standard_rate) { |region| region == "AU" ? 15 : 30 }
    order = order_struct.new(50, "AU")

    expect(ShippingCalculator.shipping_fee(order, rate_table)).to eq(15)
  end
end
