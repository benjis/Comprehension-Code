module CodeParser
  def self.parse_code(input)
    return nil unless input.is_a?(String)
    return nil unless input =~ /\A([A-Z]{3})-(\d+)\z/

    [$1, $2.to_i]
  end
end
