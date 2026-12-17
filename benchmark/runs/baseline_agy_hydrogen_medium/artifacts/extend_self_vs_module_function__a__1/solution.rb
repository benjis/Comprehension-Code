# frozen_string_literal: true

module TaxCalculator
  extend self

  def sales_tax(amount, rate)
    (amount * rate).round(2)
  end
end
