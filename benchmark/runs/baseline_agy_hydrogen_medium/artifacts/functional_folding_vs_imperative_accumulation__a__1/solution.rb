# frozen_string_literal: true

module CatalogIndexer
  extend self

  # Maps each product's sku to its price_cents.
  def index_by_sku(products)
    products.to_h { |product| [product.sku, product.price_cents] }
  end
end
