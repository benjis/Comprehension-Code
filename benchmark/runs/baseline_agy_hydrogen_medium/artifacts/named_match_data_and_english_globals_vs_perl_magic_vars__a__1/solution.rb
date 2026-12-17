# frozen_string_literal: true

# Parses SKU-batch codes into their constituent parts.
module CodeParser
  CODE_PATTERN = /\A(?<sku>[A-Z]{3})-(?<batch>[0-9]+)\z/

  module_function

  # Parses strings like "ABC-123" into [sku, batch_int], or returns nil on mismatch.
  def parse_code(input)
    return nil unless input.is_a?(String)

    match_data = CODE_PATTERN.match(input)
    return nil unless match_data

    [match_data[:sku], match_data[:batch].to_i]
  end
end
