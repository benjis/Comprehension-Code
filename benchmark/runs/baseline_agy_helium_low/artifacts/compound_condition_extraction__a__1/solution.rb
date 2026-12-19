module DiscountService
  def self.maybe_discount(user, order, discounter)
    eligible_for_discount = user.vip? && order.total > 100 && !order.discounted?
    return unless eligible_for_discount

    discounter.apply_discount(order)
  end
end
