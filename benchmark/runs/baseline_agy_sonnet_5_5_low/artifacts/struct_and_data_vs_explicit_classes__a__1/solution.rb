Coordinate = Data.define(:latitude, :longitude) do
  def northern_hemisphere?
    latitude > 0
  end
end
