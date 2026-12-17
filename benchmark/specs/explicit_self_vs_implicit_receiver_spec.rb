# frozen_string_literal: true

load ENV.fetch("SOLUTION_PATH")

RSpec.describe "explicit_self_vs_implicit_receiver" do
  it "formats full_label as code and formatted_price" do
    expect(ProductLabel.new("SKU1", 1250).full_label).to eq("SKU1: $12.50")
  end
end
