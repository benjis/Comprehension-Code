module RefundProcessor
  def self.process_refund(order, gateway)
    if order.paid?
      if order.refunded?
        nil
      else
        gateway.refund(order.charge_id)
        order.mark_refunded!
      end
    else
      nil
    end
  end
end
