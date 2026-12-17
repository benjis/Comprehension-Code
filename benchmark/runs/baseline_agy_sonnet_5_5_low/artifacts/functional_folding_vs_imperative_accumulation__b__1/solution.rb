module CatalogIndexer
  def self.index_by_sku(products)
    index = {}
    products.each do |product|
      index[product.sku] = product.price_cents
    end
    index
  end
end
