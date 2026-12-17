# frozen_string_literal: true

module CouponRules
  extend self

  def build_validator
    ->(coupon, order) do
      return false if coupon.expired?

      order.subtotal >= coupon.minimum_spend
    end
  end
end
