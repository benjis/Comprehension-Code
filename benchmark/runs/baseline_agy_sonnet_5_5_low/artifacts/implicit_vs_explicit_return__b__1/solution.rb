module Pricing
  def self.discounted_total(subtotal, rate)
    discount = subtotal * rate
    return subtotal - discount
  end
end
