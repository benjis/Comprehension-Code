# frozen_string_literal: true

load ENV.fetch("SOLUTION_PATH")

RSpec.describe "symbol_to_proc_vs_explicit_block" do
  let(:user_struct) { Struct.new(:active?, :email) }

  it "returns emails of active users preserving order" do
    users = [
      user_struct.new(true, "first@example.com"),
      user_struct.new(false, "skip@example.com"),
      user_struct.new(true, "second@example.com")
    ]

    expect(UserDirectory.active_emails(users)).to eq(["first@example.com", "second@example.com"])
  end

  it "returns an empty array when no users are active" do
    users = [user_struct.new(false, "skip@example.com")]

    expect(UserDirectory.active_emails(users)).to eq([])
  end
end
