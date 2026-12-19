# frozen_string_literal: true

module PaymentDispatcher
  module_function

  def handle_payment(payment, handler)
    status = payment.status

    if status == :captured || status == :settled
      handler.fulfill_order(payment.order)
    elsif status == :pending
      handler.schedule_check(payment)
    else
      handler.flag_failure(payment)
    end
  end
end
