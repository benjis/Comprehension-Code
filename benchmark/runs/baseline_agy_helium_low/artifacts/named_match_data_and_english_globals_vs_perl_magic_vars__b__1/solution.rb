# frozen_string_literal: true

module CodeParser
  def self.parse_code(input)
    return nil unless input.is_a?(String)

    [$1, $2.to_i] if input =~ /\A([A-Z]{3})-(\d+)\z/
  end
end
