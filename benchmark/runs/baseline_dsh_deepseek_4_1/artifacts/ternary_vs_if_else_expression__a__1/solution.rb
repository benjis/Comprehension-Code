module ShippingCalculator
  def self.shipping_fee(order, rate_table)
    order.subtotal >= 100 ? 0 : rate_table.standard_rate(order.region)
  end
end
