# frozen_string_literal: true

load ENV.fetch("SOLUTION_PATH")

RSpec.describe "symbolic_vs_english_boolean_operators" do
  it "serializes found user and returns nil without calling serializer when missing" do
    serialized = []
    serializer = Object.new
    serializer.define_singleton_method(:serialize) do |user|
      serialized << user
      "serialized:#{user}"
    end
    repo = Object.new
    repo.define_singleton_method(:find_by_id) { |id| id == 1 ? "alice" : nil }

    expect(ProfileLoader.load_profile(1, repo, serializer)).to eq("serialized:alice")
    expect(ProfileLoader.load_profile(2, repo, serializer)).to be_nil
    expect(serialized).to eq(["alice"])
  end
end
