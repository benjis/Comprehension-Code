module ShippingCalculator
  def self.shipping_fee(order, rate_table)
    if order.subtotal >= 100
      0
    else
      rate_table.standard_rate(order.region)
    end
  end
end
