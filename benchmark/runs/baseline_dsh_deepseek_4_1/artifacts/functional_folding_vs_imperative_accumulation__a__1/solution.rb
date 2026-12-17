module CatalogIndexer
  module_function

  def index_by_sku(products)
    products.each_with_object({}) do |product, index|
      index[product.sku] = product.price_cents
    end
  end
end
