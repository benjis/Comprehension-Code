# frozen_string_literal: true

module CouponRules
  extend self

  def build_validator
    lambda do |coupon, order|
      return false if coupon.expired?

      order.subtotal >= coupon.minimum_spend
    end
  end
end
