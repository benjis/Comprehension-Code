module RefundProcessor
  def self.process_refund(order, gateway)
    return nil unless order.paid?
    return nil if order.refunded?

    gateway.refund(order.charge_id)
    order.mark_refunded!
  end
end
