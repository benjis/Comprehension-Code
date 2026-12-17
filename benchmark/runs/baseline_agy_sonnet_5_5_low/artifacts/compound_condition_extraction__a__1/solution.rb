module DiscountService
  def self.maybe_discount(user, order, discounter)
    discounter.apply_discount(order) if eligible?(user, order)
  end

  def self.eligible?(user, order)
    user.vip? && order.total > 100 && !order.discounted?
  end
  private_class_method :eligible?
end
