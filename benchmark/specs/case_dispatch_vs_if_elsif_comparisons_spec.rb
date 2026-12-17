# frozen_string_literal: true

load ENV.fetch("SOLUTION_PATH")

RSpec.describe "case_dispatch_vs_if_elsif_comparisons" do
  let(:payment_struct) { Struct.new(:status, :order) }

  it "dispatches captured/settled, pending, and failed payments appropriately" do
    events = []
    handler = Object.new
    handler.define_singleton_method(:fulfill_order) { |order| events << [:fulfill, order] }
    handler.define_singleton_method(:schedule_check) { |p| events << [:check, p.status] }
    handler.define_singleton_method(:flag_failure) { |p| events << [:fail, p.status] }

    PaymentDispatcher.handle_payment(payment_struct.new(:captured, :o1), handler)
    PaymentDispatcher.handle_payment(payment_struct.new(:settled, :o2), handler)
    PaymentDispatcher.handle_payment(payment_struct.new(:pending, :o3), handler)
    PaymentDispatcher.handle_payment(payment_struct.new(:failed, :o4), handler)

    expect(events).to eq([%i[fulfill o1], %i[fulfill o2], %i[check pending], %i[fail failed]])
  end
end
