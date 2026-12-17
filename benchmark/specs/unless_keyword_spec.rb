# frozen_string_literal: true

load ENV.fetch("SOLUTION_PATH")

RSpec.describe "unless_keyword" do
  let(:user_struct) { Struct.new(:active?, :inactive?) }

  it "redirects to login when user is not active and does nothing when active" do
    calls = []
    controller = Object.new
    controller.define_singleton_method(:redirect_to_login) { calls << :redirect }

    AccessGate.check_access(user_struct.new(true, false), controller)
    expect(calls).to eq([])

    AccessGate.check_access(user_struct.new(false, true), controller)
    expect(calls).to eq([:redirect])
  end
end
