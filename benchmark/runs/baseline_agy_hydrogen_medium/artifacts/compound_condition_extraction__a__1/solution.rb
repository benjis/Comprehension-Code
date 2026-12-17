module DiscountService
  extend self

  # Applies a discount when the user is a VIP, order total exceeds 100, and order is not yet discounted.
  def maybe_discount(user, order, discounter)
    return unless eligible_for_discount?(user, order)

    discounter.apply_discount(order)
  end

  private

  def eligible_for_discount?(user, order)
    user.vip? && order.total > 100 && !order.discounted?
  end
end
