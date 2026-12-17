module AddressLookup
  def self.billing_postal_code(order)
    order&.customer&.billing_address&.postal_code
  end
end
