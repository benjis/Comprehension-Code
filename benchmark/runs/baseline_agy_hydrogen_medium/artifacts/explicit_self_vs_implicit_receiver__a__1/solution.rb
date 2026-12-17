# Represents a product label with a code and formatted price.
class ProductLabel
  attr_reader :code, :price_cents

  def initialize(code, price_cents)
    @code = code
    @price_cents = price_cents
  end

  def formatted_price
    "$#{'%.2f' % (price_cents / 100.0)}"
  end

  def full_label
    "#{code}: #{formatted_price}"
  end
end
