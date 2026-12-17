module RefundProcessor
  extend self

  # Processes a refund for a paid, unrefunded order through the given gateway.
  def process_refund(order, gateway)
    return nil unless order && gateway
    return nil unless order.paid?
    return nil if order.refunded?

    gateway.refund(order.charge_id)
    order.mark_refunded!
  end
end
