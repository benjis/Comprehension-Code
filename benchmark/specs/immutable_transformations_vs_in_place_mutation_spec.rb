# frozen_string_literal: true

load ENV.fetch("SOLUTION_PATH")

RSpec.describe "immutable_transformations_vs_in_place_mutation" do
  it "strips, downcases, and deduplicates tags" do
    tags = [" Ruby ", "ruby", "Rails"].map(&:dup)
    expect(TagNormalizer.normalize_tags(tags)).to eq(%w[ruby rails])
  end
end
