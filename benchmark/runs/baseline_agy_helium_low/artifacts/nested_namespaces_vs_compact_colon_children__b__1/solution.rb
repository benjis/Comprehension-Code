# frozen_string_literal: true

class Billing::Invoice
  def currency
    Billing::DEFAULT_CURRENCY
  end
end
