# frozen_string_literal: true

load ENV.fetch("SOLUTION_PATH")

RSpec.describe "hash_value_omission_vs_explicit_key_values" do
  it "forwards order_id, customer, total, and issued_at Time as keyword arguments" do
    received = nil
    receipt_class = Class.new do
      define_singleton_method(:new) do |**kwargs|
        received = kwargs
        kwargs
      end
    end

    result = ReceiptBuilder.build_receipt("ORD-1", "Alice", 99.5, receipt_class)
    expect(result).to eq(received)
    expect(received[:order_id]).to eq("ORD-1")
    expect(received[:customer]).to eq("Alice")
    expect(received[:total]).to eq(99.5)
    expect(received[:issued_at]).to be_a(Time)
  end
end
