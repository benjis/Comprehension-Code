# frozen_string_literal: true

load ENV.fetch("SOLUTION_PATH")

RSpec.describe "immutable_transformations_vs_in_place_mutation" do
  it "strips, downcases, and deduplicates tags" do
    expect(TagNormalizer.normalize_tags([" Ruby ", "ruby", "Rails"])).to eq(%w[ruby rails])
  end
end
