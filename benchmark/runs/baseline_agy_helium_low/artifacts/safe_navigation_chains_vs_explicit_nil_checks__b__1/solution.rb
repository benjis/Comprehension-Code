# frozen_string_literal: true

module AddressLookup
  def self.billing_postal_code(order)
    return nil if order.nil?

    customer = order.customer
    return nil if customer.nil?

    billing_address = customer.billing_address
    return nil if billing_address.nil?

    billing_address.postal_code
  end
end
