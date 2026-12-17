module DiscountService
  def self.maybe_discount(user, order, discounter)
    if user.vip? && order.total > 100 && !order.discounted?
      discounter.apply_discount(order)
    end
  end
end
