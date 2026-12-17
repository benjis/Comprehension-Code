# frozen_string_literal: true

load ENV.fetch("SOLUTION_PATH")

RSpec.describe "negated_if_else_order" do
  let(:user_struct) { Struct.new(:verified?) }

  it "routes verified users to full access and unverified users to verification banner" do
    events = []
    app = Object.new
    app.define_singleton_method(:grant_full_access) { events << :full }
    app.define_singleton_method(:show_verification_banner) { events << :banner }

    VerificationRouter.route_user(user_struct.new(true), app)
    VerificationRouter.route_user(user_struct.new(false), app)

    expect(events).to eq(%i[full banner])
  end
end
