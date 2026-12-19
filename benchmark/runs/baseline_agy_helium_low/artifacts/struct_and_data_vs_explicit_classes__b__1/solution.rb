# frozen_string_literal: true

class Coordinate
  attr_reader :latitude, :longitude

  def initialize(latitude:, longitude:)
    @latitude = latitude
    @longitude = longitude
  end

  def northern_hemisphere?
    latitude > 0
  end
end
