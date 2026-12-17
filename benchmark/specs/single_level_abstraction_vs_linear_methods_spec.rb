# frozen_string_literal: true

require "csv"

load ENV.fetch("SOLUTION_PATH")

RSpec.describe "single_level_abstraction_vs_linear_methods" do
  it "filters invalid CSV rows and passes normalized hashes to repo.insert_all!" do
    inserted = nil
    repo = Object.new
    repo.define_singleton_method(:insert_all!) { |rows| inserted = rows }

    csv_text = "sku,qty\nA1,2\n,5\nB2,0\nC3,4\n"
    OrderImporter.new.import(csv_text, repo)

    expect(inserted).to eq([{ sku: "A1", qty: 2 }, { sku: "C3", qty: 4 }])
  end
end
