# frozen_string_literal: true

load ENV.fetch("SOLUTION_PATH")

RSpec.describe "named_match_data_and_english_globals_vs_perl_magic_vars" do
  it "parses SKU and integer batch or returns nil when unmatched" do
    expect(CodeParser.parse_code("ABC-123")).to eq(["ABC", 123])
    expect(CodeParser.parse_code("invalid")).to be_nil
  end
end
