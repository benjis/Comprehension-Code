module ShippingCalculator
  extend self

  # Calculates the shipping fee for an order based on its subtotal and region.
  def shipping_fee(order, rate_table)
    if order.subtotal >= 100
      0
    else
      rate_table.standard_rate(order.region)
    end
  end
end
