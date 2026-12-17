# frozen_string_literal: true

load ENV.fetch("SOLUTION_PATH")

RSpec.describe "modifier_conditionals_vs_block_conditionals" do
  let(:invoice_struct) { Struct.new(:draft?, :past_due?) }

  it "notifies mailer only when not draft and past due" do
    sent = []
    mailer = Object.new
    mailer.define_singleton_method(:overdue) { |inv| sent << inv }

    inv1 = invoice_struct.new(true, true)
    inv2 = invoice_struct.new(false, true)
    inv3 = invoice_struct.new(false, false)

    InvoiceNotifier.notify_admin(inv1, mailer)
    InvoiceNotifier.notify_admin(inv2, mailer)
    InvoiceNotifier.notify_admin(inv3, mailer)

    expect(sent).to eq([inv2])
  end
end
