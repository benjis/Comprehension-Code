module CartCalculator
  def self.total_cents(line_items)
    line_items.sum { _1.price_cents * _1.quantity }
  end
end
