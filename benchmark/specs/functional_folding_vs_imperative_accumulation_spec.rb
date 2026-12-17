# frozen_string_literal: true

load ENV.fetch("SOLUTION_PATH")

RSpec.describe "functional_folding_vs_imperative_accumulation" do
  let(:product_struct) { Struct.new(:sku, :price_cents) }

  it "maps product skus to price_cents and returns empty hash for empty input" do
    products = [product_struct.new("A1", 100), product_struct.new("B2", 250)]
    expect(CatalogIndexer.index_by_sku(products)).to eq({ "A1" => 100, "B2" => 250 })
    expect(CatalogIndexer.index_by_sku([])).to eq({})
  end
end
