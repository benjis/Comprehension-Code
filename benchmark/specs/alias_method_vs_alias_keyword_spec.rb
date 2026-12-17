# frozen_string_literal: true

load ENV.fetch("SOLUTION_PATH")

RSpec.describe "alias_method_vs_alias_keyword" do
  it "aliases enabled? to active?" do
    expect(Subscription.new(:active).enabled?).to be(true)
    expect(Subscription.new(:paused).enabled?).to be(false)
  end
end
