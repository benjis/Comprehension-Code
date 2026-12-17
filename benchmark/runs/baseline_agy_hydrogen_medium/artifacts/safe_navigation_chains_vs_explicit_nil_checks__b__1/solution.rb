# frozen_string_literal: true

module AddressLookup
  extend self

  # Returns the billing address postal code for an order, or nil if any step is nil.
  def billing_postal_code(order)
    return nil if order.nil?

    customer = order.customer
    return nil if customer.nil?

    billing_address = customer.billing_address
    return nil if billing_address.nil?

    billing_address.postal_code
  end
end
