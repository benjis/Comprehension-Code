# frozen_string_literal: true

load ENV.fetch("SOLUTION_PATH")

RSpec.describe "safe_navigation_chains_vs_explicit_nil_checks" do
  let(:addr_struct) { Struct.new(:postal_code) }
  let(:cust_struct) { Struct.new(:billing_address) }
  let(:order_struct) { Struct.new(:customer) }

  it "returns postal_code when all objects are present and nil when any link is nil" do
    full_order = order_struct.new(cust_struct.new(addr_struct.new("2000")))
    expect(AddressLookup.billing_postal_code(full_order)).to eq("2000")
    expect(AddressLookup.billing_postal_code(nil)).to be_nil
    expect(AddressLookup.billing_postal_code(order_struct.new(nil))).to be_nil
    expect(AddressLookup.billing_postal_code(order_struct.new(cust_struct.new(nil)))).to be_nil
  end
end
