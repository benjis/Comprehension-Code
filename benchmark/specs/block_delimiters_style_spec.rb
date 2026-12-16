# frozen_string_literal: true

load ENV.fetch("SOLUTION_PATH")

RSpec.describe "block_delimiters_style" do
  let(:user_struct) { Struct.new(:name) }

  it "calls sync_profile and send_welcome for every user and returns all names" do
    users = [user_struct.new("Alice"), user_struct.new("Bob")]
    synced = []
    welcomed = []
    notifier = Object.new
    notifier.define_singleton_method(:sync_profile) { |user| synced << user.name }
    notifier.define_singleton_method(:send_welcome) { |user| welcomed << user.name }

    names = OnboardingBatch.notify_and_collect_names(users, notifier)

    expect(synced).to eq(%w[Alice Bob])
    expect(welcomed).to eq(%w[Alice Bob])
    expect(names).to eq(%w[Alice Bob])
  end
end
