module CouponRules
  module_function

  def build_validator
    ->(coupon, order) { !coupon.expired? && order.subtotal >= coupon.minimum_spend }
  end
end
