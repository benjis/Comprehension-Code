# frozen_string_literal: true

module CatalogIndexer
  module_function

  def index_by_sku(products)
    index = {}
    products.each do |product|
      index[product.sku] = product.price_cents
    end
    index
  end
end
