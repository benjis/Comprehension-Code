module CartCalculator
  def self.total_cents(line_items)
    line_items.sum { it.price_cents * it.quantity }
  end
end
