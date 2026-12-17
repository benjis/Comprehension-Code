# frozen_string_literal: true

load ENV.fetch("SOLUTION_PATH")

RSpec.describe "pattern_matching_vs_imperative_destructuring" do
  it "records valid charge.succeeded payments and logs unhandled payloads" do
    recorded = []
    unhandled = []
    processor = Object.new
    processor.define_singleton_method(:record_payment) { |id, amt| recorded << [id, amt] }
    processor.define_singleton_method(:log_unhandled) { |payload| unhandled << payload }

    good = { event: "charge.succeeded", data: { id: "ch_1", amount: 500 } }
    bad_amt = { event: "charge.succeeded", data: { id: "ch_2", amount: "500" } }
    other_ev = { event: "charge.failed", data: { id: "ch_3", amount: 500 } }

    WebhookRouter.handle_webhook(good, processor)
    WebhookRouter.handle_webhook(bad_amt, processor)
    WebhookRouter.handle_webhook(other_ev, processor)

    expect(recorded).to eq([["ch_1", 500]])
    expect(unhandled).to eq([bad_amt, other_ev])
  end
end
