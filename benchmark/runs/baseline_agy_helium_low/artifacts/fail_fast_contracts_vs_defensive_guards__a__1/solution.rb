module DiscountCalculator
  module_function

  def apply_discount(items, percent)
    items.sum { |item| item.price * (1 - percent) }
  end
end
