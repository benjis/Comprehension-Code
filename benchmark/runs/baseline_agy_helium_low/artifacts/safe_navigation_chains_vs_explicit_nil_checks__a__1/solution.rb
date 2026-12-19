# frozen_string_literal: true

module AddressLookup
  module_function

  def billing_postal_code(order)
    order&.customer&.billing_address&.postal_code
  end
end
