# frozen_string_literal: true

module CartCalculator
  extend self

  def total_cents(line_items)
    line_items.sum { it.price_cents * it.quantity }
  end
end
