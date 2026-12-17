# frozen_string_literal: true

module DiscountCalculator
  module_function

  def apply_discount(items, percent)
    items.sum(0.0) { |item| item.price * (1 - percent) }
  end
end
