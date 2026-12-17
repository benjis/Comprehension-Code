module CartCalculator
  def self.total_cents(line_items)
    line_items.sum do |item|
      item.price_cents * item.quantity
    end
  end
end
