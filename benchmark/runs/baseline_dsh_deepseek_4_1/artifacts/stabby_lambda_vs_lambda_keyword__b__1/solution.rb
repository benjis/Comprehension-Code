module CouponRules
  def self.build_validator
    ->(coupon, order) { !coupon.expired? && order.subtotal >= coupon.minimum_spend }
  end
end
