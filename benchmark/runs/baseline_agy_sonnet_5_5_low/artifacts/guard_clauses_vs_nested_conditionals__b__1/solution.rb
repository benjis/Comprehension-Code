module RefundProcessor
  def self.process_refund(order, gateway)
    result = nil
    if order.paid?
      if !order.refunded?
        gateway.refund(order.charge_id)
        result = order.mark_refunded!
      end
    end
    result
  end
end
