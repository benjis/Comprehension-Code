module PaymentDispatcher
  module_function

  def handle_payment(payment, handler)
    case payment.status
    when :captured, :settled
      handler.fulfill_order(payment.order)
    when :pending
      handler.schedule_check(payment)
    else
      handler.flag_failure(payment)
    end
  end
end
