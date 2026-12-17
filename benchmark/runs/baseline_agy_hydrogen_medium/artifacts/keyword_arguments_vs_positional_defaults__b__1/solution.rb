class PaymentGateway
  # Charges the given amount in the specified currency, optionally capturing immediately.
  def charge(amount, currency = "USD", capture = true)
    { amount: amount, currency: currency, capture: capture }
  end
end
