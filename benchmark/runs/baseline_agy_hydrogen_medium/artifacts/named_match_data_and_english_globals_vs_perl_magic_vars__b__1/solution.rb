module CodeParser
  module_function

  def parse_code(input)
    return nil unless input.is_a?(String)
    return nil unless input =~ /\A([A-Z]{3})-([0-9]+)\z/

    [$1, $2.to_i]
  end
end
