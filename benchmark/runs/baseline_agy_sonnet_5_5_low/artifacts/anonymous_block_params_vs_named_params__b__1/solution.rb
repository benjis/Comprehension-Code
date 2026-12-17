module CartCalculator
  def self.total_cents(line_items)
    line_items.sum { |line_item| line_item.price_cents * line_item.quantity }
  end
end
