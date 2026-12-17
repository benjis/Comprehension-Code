module DiscountCalculator
  # Applies a discount percentage to a collection of priced items.
  #
  # items   - Array of objects responding to #price (Numeric)
  # percent - Float between 0.0 and 1.0
  #
  # Returns the sum of item.price * (1 - percent), or 0.0 when there are no items.
  def self.apply_discount(items, percent)
    return 0.0 if items.nil?
    raise ArgumentError, "items must be an Array" unless items.is_a?(Array)
    return 0.0 if items.empty?

    unless percent.is_a?(Numeric) && !percent.is_a?(Complex)
      raise ArgumentError, "percent must be a Numeric"
    end
    if percent.nan? || percent < 0.0 || percent > 1.0
      raise ArgumentError, "percent must be between 0.0 and 1.0"
    end

    multiplier = 1.0 - percent.to_f

    items.reduce(0.0) do |total, item|
      if item.nil?
        raise ArgumentError, "items must not contain nil"
      end
      unless item.respond_to?(:price)
        raise ArgumentError, "each item must respond to #price"
      end

      price = item.price
      unless price.is_a?(Numeric) && !price.is_a?(Complex)
        raise ArgumentError, "item price must be a Numeric"
      end
      if price.respond_to?(:nan?) && price.nan?
        raise ArgumentError, "item price must be a finite number"
      end

      total + (price * multiplier)
    end
  end
end
