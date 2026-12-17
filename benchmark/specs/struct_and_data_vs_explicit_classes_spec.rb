# frozen_string_literal: true

load ENV.fetch("SOLUTION_PATH")

RSpec.describe "struct_and_data_vs_explicit_classes" do
  it "exposes latitude/longitude readers and northern_hemisphere? predicate" do
    north = Coordinate.new(latitude: 10, longitude: 20)
    south = Coordinate.new(latitude: -33, longitude: 151)

    expect(north.latitude).to eq(10)
    expect(north.longitude).to eq(20)
    expect(north.northern_hemisphere?).to be(true)
    expect(south.northern_hemisphere?).to be(false)
  end
end
