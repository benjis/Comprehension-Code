module TaxCalculator
  module_function

  def sales_tax(amount, rate)
    (amount * rate).round(2)
  end
end
