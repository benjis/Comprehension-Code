module CouponRules
  def self.build_validator
    lambda do |coupon, order|
      return false if coupon.expired?

      order.subtotal >= coupon.minimum_spend
    end
  end
end
