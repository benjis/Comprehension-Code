# frozen_string_literal: true

load ENV.fetch("SOLUTION_PATH")

RSpec.describe "class_self_block_vs_def_self_methods" do
  it "formats zero-padded invoice numbers and keeps format_seq private" do
    expect(InvoiceNumber.next_for(42)).to eq("INV-000042")
    expect(InvoiceNumber.respond_to?(:format_seq)).to be(false)
  end
end
