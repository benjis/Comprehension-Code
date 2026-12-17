# frozen_string_literal: true

load ENV.fetch("SOLUTION_PATH")

RSpec.describe "compound_condition_extraction" do
  let(:user_struct) { Struct.new(:vip?) }
  let(:order_struct) { Struct.new(:total, :discounted?) }

  it "applies discount only when vip, total > 100, and not yet discounted" do
    applied = []
    discounter = Object.new
    discounter.define_singleton_method(:apply_discount) { |order| applied << order }

    eligible = order_struct.new(150, false)
    DiscountService.maybe_discount(user_struct.new(true), eligible, discounter)
    DiscountService.maybe_discount(user_struct.new(false), order_struct.new(150, false), discounter)
    DiscountService.maybe_discount(user_struct.new(true), order_struct.new(100, false), discounter)
    DiscountService.maybe_discount(user_struct.new(true), order_struct.new(150, true), discounter)

    expect(applied).to eq([eligible])
  end
end
