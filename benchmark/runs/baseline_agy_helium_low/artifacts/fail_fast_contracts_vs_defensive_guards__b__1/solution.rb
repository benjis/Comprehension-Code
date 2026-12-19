# frozen_string_literal: true

module DiscountCalculator
  module_function

  def apply_discount(items, percent)
    raise ArgumentError, "items must be an Array" if items.nil? || !items.is_a?(Array)
    if percent.nil? || !percent.is_a?(Numeric) || (percent.respond_to?(:nan?) && percent.nan?)
      raise ArgumentError, "percent must be a Numeric between 0.0 and 1.0"
    end
    raise ArgumentError, "percent must be between 0.0 and 1.0" if percent < 0.0 || percent > 1.0

    return 0.0 if items.empty?

    multiplier = 1.0 - percent.to_f
    items.sum(0.0) do |item|
      raise ArgumentError, "each item must respond to :price" if item.nil? || !item.respond_to?(:price)

      price = item.price
      raise ArgumentError, "item.price must be Numeric" if price.nil? || !price.is_a?(Numeric)

      price * multiplier
    end
  end
end
