# frozen_string_literal: true

module Billing
  DEFAULT_CURRENCY = "AUD"
end

load ENV.fetch("SOLUTION_PATH")

RSpec.describe "nested_namespaces_vs_compact_colon_children" do
  it "defines Billing::Invoice returning Billing::DEFAULT_CURRENCY" do
    expect(Billing::Invoice.new.currency).to eq("AUD")
  end
end
