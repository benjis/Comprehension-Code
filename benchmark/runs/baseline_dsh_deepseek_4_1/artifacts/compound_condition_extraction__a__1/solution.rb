module DiscountService
  def self.maybe_discount(user, order, discounter)
    eligible = user.vip? && order.total > 100 && !order.discounted?
    discounter.apply_discount(order) if eligible
  end
end
