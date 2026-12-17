module CodeParser
  PATTERN = /\A(?<sku>[A-Z]{3})-(?<batch>\d+)\z/

  def self.parse_code(input)
    match_data = PATTERN.match(input)
    return nil unless match_data

    [match_data[:sku], match_data[:batch].to_i]
  end
end
