# frozen_string_literal: true

module CartCalculator
  extend self

  def total_cents(line_items)
    line_items.sum { |item| item.price_cents * item.quantity }
  end
end
