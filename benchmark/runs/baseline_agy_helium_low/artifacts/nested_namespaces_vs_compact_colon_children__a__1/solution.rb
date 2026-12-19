# frozen_string_literal: true

module Billing
  class Invoice
    def currency
      Billing::DEFAULT_CURRENCY
    end
  end
end
