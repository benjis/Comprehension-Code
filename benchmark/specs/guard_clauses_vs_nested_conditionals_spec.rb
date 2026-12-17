# frozen_string_literal: true

load ENV.fetch("SOLUTION_PATH")

def build_refund_order(paid:, refunded:)
  marked = []
  order = Object.new
  order.define_singleton_method(:paid?) { paid }
  order.define_singleton_method(:refunded?) { refunded }
  order.define_singleton_method(:charge_id) { "ch_1" }
  order.define_singleton_method(:mark_refunded!) { marked << true }
  [order, marked]
end

RSpec.describe "guard_clauses_vs_nested_conditionals" do
  it "refunds and marks refunded only when paid and not yet refunded" do
    order, marked = build_refund_order(paid: true, refunded: false)
    refunds = []
    gateway = Object.new
    gateway.define_singleton_method(:refund) { |id| refunds << id }

    RefundProcessor.process_refund(order, gateway)
    expect(refunds).to eq(["ch_1"])
    expect(marked).to eq([true])
  end

  it "does nothing and returns nil when unpaid or already refunded" do
    [[false, false], [true, true]].each do |paid, refunded|
      order, marked = build_refund_order(paid: paid, refunded: refunded)
      refunds = []
      gateway = Object.new
      gateway.define_singleton_method(:refund) { |id| refunds << id }

      expect(RefundProcessor.process_refund(order, gateway)).to be_nil
      expect(refunds).to eq([])
      expect(marked).to eq([])
    end
  end
end
