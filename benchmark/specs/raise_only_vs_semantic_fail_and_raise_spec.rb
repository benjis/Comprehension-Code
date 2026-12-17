# frozen_string_literal: true

load ENV.fetch("SOLUTION_PATH")

RSpec.describe "raise_only_vs_semantic_fail_and_raise" do
  it "raises ArgumentError when amount exceeds balance and rolls back on gateway RuntimeError" do
    rolled_back = []
    gateway = Object.new
    gateway.define_singleton_method(:debit) { |_amt| raise "network down" }
    gateway.define_singleton_method(:rollback) { rolled_back << true }

    wallet = Wallet.new(100, gateway)
    expect { wallet.withdraw(150) }.to raise_error(ArgumentError, /Insufficient funds/)
    expect { wallet.withdraw(50) }.to raise_error(RuntimeError, /network down/)
    expect(rolled_back).to eq([true])
  end
end
