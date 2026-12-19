module RefundProcessor
  module_function

  def process_refund(order, gateway)
    return unless order.paid?
    return if order.refunded?

    gateway.refund(order.charge_id)
    order.mark_refunded!
  end
end
