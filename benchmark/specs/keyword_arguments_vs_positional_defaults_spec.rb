# frozen_string_literal: true

load ENV.fetch("SOLUTION_PATH")

RSpec.describe "keyword_arguments_vs_positional_defaults" do
  it "supports default currency USD and capture true plus overriding both" do
    gw = PaymentGateway.new
    params = gw.method(:charge).parameters
    if params.any? { |type, _| %i[key keyreq].include?(type) }
      first_is_kw = %i[key keyreq].include?(params.first[0])
      res1 = first_is_kw ? gw.charge(amount: 100) : gw.charge(100)
      res2 = if first_is_kw
               gw.charge(amount: 50, currency: "AUD",
                         capture: false)
             else
               gw.charge(50,
                         currency: "AUD", capture: false)
             end
    else
      res1 = gw.charge(100)
      res2 = gw.charge(50, "AUD", false)
    end

    expect(res1).to eq({ amount: 100, currency: "USD", capture: true })
    expect(res2).to eq({ amount: 50, currency: "AUD", capture: false })
  end
end
