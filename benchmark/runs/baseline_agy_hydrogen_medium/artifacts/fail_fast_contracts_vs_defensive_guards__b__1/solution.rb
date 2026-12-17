# frozen_string_literal: true

module DiscountCalculator
  extend self

  # Calculates the total discounted price across items.
  #
  # @param items [Array<#price>, nil] objects responding to #price (Numeric)
  # @param percent [Numeric] discount fraction between 0.0 and 1.0
  # @return [Float] sum of item.price * (1 - percent)
  def apply_discount(items, percent)
    return 0.0 if items.nil?
    raise TypeError, "items must be an Array" unless items.is_a?(Array)
    return 0.0 if items.empty?

    validate_percent!(percent)

    multiplier = 1.0 - percent.to_f
    total = 0.0

    items.each do |item|
      next if item.nil?
      raise TypeError, "each item must respond to :price" unless item.respond_to?(:price)

      price = item.price
      next if price.nil?
      raise TypeError, "item.price must be a finite Numeric" unless valid_numeric?(price)

      total += price * multiplier
    end

    total
  end

  private

  def validate_percent!(percent)
    raise TypeError, "percent must be a finite Numeric" unless valid_numeric?(percent)
    return if percent >= 0.0 && percent <= 1.0

    raise ArgumentError, "percent must be between 0.0 and 1.0"
  end

  def valid_numeric?(value)
    return false unless value.is_a?(Numeric)
    return false if value.is_a?(Complex)
    return false if value.respond_to?(:finite?) && !value.finite?

    true
  end
end
