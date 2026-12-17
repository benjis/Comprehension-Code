module Pricing
  def self.discounted_total(subtotal, rate)
    discount = subtotal * rate
    subtotal - discount
  end
end
