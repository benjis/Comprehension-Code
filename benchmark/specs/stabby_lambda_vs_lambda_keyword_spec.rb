# frozen_string_literal: true

load ENV.fetch("SOLUTION_PATH")

RSpec.describe "stabby_lambda_vs_lambda_keyword" do
  let(:coupon_struct) { Struct.new(:expired?, :minimum_spend) }
  let(:order_struct) { Struct.new(:subtotal) }

  it "returns false when the coupon is expired" do
    validator = CouponRules.build_validator
    coupon = coupon_struct.new(true, 50)
    order = order_struct.new(200)

    expect(validator.call(coupon, order)).to be(false)
  end

  it "returns true when not expired and subtotal meets minimum spend" do
    validator = CouponRules.build_validator
    coupon = coupon_struct.new(false, 50)
    order = order_struct.new(200)

    expect(validator.call(coupon, order)).to be(true)
  end

  it "returns false when not expired and subtotal is below minimum spend" do
    validator = CouponRules.build_validator
    coupon = coupon_struct.new(false, 50)
    order = order_struct.new(20)

    expect(validator.call(coupon, order)).to be(false)
  end
end
