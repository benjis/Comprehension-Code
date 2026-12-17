module Pricing
  extend self

  def discounted_total(subtotal, rate)
    discount = subtotal * rate
    subtotal - discount
  end
end
