# frozen_string_literal: true

load ENV.fetch("SOLUTION_PATH")

RSpec.describe "separate_select_map_vs_filter_map" do
  let(:user_struct) { Struct.new(:active?, :email) }

  it "returns emails of active users only" do
    users = [
      user_struct.new(true, "a@example.com"),
      user_struct.new(false, "b@example.com"),
      user_struct.new(true, "c@example.com")
    ]

    expect(EmailExtractor.active_emails(users)).to eq(["a@example.com", "c@example.com"])
  end

  it "returns an empty array when none are active" do
    users = [user_struct.new(false, "b@example.com")]

    expect(EmailExtractor.active_emails(users)).to eq([])
  end
end
