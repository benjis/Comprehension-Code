# frozen_string_literal: true

load ENV.fetch("SOLUTION_PATH")

RSpec.describe "inline_vs_grouped_access_modifiers" do
  it "issues token and keeps sign_payload private" do
    gen = TokenGenerator.new
    expect(gen.issue(42)).to eq("token:42")
    expect(gen.respond_to?(:sign_payload)).to be(false)
  end
end
