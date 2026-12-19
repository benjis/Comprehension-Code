module CartCalculator
  module_function

  def total_cents(line_items)
    line_items.sum { |item| item.price_cents * item.quantity }
  end
end
