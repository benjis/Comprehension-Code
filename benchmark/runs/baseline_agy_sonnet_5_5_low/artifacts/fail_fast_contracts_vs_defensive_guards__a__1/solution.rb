module DiscountCalculator
  def self.apply_discount(items, percent)
    items.sum { |item| item.price * (1 - percent) }
  end
end
