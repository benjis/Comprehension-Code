module DiscountCalculator
  def self.apply_discount(items, percent)
    raise ArgumentError, 'items must not be nil' if items.nil?
    raise TypeError, 'items must be an Array' unless items.is_a?(Array)
    raise ArgumentError, 'percent must not be nil' if percent.nil?
    raise TypeError, 'percent must be Numeric' unless percent.is_a?(Numeric)
    unless percent.between?(0.0, 1.0)
      raise ArgumentError, 'percent must be between 0.0 and 1.0'
    end
    return 0.0 if items.empty?

    items.sum(0.0) do |item|
      raise ArgumentError, 'item must not be nil' if item.nil?
      raise TypeError, 'item must respond to price' unless item.respond_to?(:price)

      price = item.price
      raise ArgumentError, 'price must not be nil' if price.nil?
      raise TypeError, 'price must be Numeric' unless price.is_a?(Numeric)

      price * (1 - percent)
    end
  end
end
