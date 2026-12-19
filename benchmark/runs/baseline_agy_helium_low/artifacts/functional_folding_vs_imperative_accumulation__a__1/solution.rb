module CatalogIndexer
  def self.index_by_sku(products)
    products.to_h { |product| [product.sku, product.price_cents] }
  end
end
