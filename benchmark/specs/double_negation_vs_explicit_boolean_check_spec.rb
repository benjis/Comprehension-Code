# frozen_string_literal: true

load ENV.fetch("SOLUTION_PATH")

RSpec.describe "double_negation_vs_explicit_boolean_check" do
  it "returns strict true when verified_at is present and strict false when nil" do
    expect(UserAccount.new(Time.now).verified?).to be(true)
    expect(UserAccount.new(nil).verified?).to be(false)
  end
end
