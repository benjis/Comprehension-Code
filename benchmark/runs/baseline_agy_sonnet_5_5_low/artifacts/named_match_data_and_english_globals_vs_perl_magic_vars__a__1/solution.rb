require 'English'

module CodeParser
  PATTERN = /\A(?<sku>[A-Z]{3})-(?<batch>\d+)\z/

  def self.parse_code(input)
    return nil unless input.is_a?(String)

    m = PATTERN.match(input)
    return nil unless m

    [m[:sku], m[:batch].to_i]
  end
end
