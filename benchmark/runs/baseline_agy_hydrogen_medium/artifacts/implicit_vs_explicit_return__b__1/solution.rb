module Pricing
  extend self

  # Returns the subtotal after subtracting the percentage discount.
  def discounted_total(subtotal, rate)
    discount = subtotal * rate
    return subtotal - discount
  end
end
