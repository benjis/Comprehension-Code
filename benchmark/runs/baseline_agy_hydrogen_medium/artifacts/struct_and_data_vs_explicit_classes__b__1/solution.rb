class Coordinate
  attr_reader :latitude, :longitude

  def initialize(latitude:, longitude:)
    @latitude = latitude
    @longitude = longitude
  end

  def northern_hemisphere?
    latitude > 0
  end

  def ==(other)
    other.is_a?(Coordinate) && latitude == other.latitude && longitude == other.longitude
  end
  alias eql? ==

  def hash
    [self.class, latitude, longitude].hash
  end
end
