# frozen_string_literal: true

module CodeParser
  CODE_PATTERN = /\A(?<sku>[A-Z]{3})-(?<batch>\d+)\z/

  module_function

  def parse_code(input)
    return nil unless input.is_a?(String)

    match = CODE_PATTERN.match(input)
    return nil unless match

    [match[:sku], match[:batch].to_i]
  end
end
