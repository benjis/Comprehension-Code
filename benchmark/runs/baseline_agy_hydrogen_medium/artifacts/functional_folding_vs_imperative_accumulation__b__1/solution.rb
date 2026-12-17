module CatalogIndexer
  extend self

  def index_by_sku(products)
    indexed = {}
    products.each do |product|
      indexed[product.sku] = product.price_cents
    end
    indexed
  end
end
