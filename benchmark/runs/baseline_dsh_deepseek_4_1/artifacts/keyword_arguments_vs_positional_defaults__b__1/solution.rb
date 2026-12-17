class PaymentGateway
  def charge(amount, currency = "USD", capture = true)
    { amount: amount, currency: currency, capture: capture }
  end
end
