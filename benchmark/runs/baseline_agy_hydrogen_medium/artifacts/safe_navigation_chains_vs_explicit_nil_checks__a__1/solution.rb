# frozen_string_literal: true

# Provides nil-safe address lookup helpers for orders.
module AddressLookup
  extend self

  # Returns the billing address postal code for +order+, or +nil+ if any intermediate value is +nil+.
  def billing_postal_code(order)
    order&.customer&.billing_address&.postal_code
  end
end
