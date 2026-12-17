# frozen_string_literal: true

load ENV.fetch("SOLUTION_PATH")

RSpec.describe "hash_fetch_vs_bracket_access" do
  it "builds connection params with explicit or default retries" do
    expect(ConnectionConfig.build_connection_params({ host: "db.local", retries: 5 }))
      .to eq({ host: "db.local", retries: 5 })
    expect(ConnectionConfig.build_connection_params({ host: "db.local" }))
      .to eq({ host: "db.local", retries: 3 })
  end
end
