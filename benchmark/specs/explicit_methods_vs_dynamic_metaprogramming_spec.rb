# frozen_string_literal: true

load ENV.fetch("SOLUTION_PATH")

RSpec.describe "explicit_methods_vs_dynamic_metaprogramming" do
  it "provides pending?, paid?, and cancelled? predicates" do
    paid = OrderStatus.new(:paid)
    expect(paid.paid?).to be(true)
    expect(paid.pending?).to be(false)
    expect(paid.cancelled?).to be(false)
  end
end
