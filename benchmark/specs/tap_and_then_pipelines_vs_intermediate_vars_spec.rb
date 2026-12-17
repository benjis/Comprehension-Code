# frozen_string_literal: true

load ENV.fetch("SOLUTION_PATH")

RSpec.describe "tap_and_then_pipelines_vs_intermediate_vars" do
  let(:config_struct) { Struct.new(:base_url, :timeout, :token) }

  it "returns configured client instance with base_url, timeout, and Authorization header" do
    client_class = Class.new do
      attr_reader :base_url, :headers
      attr_accessor :timeout

      def initialize(base_url)
        @base_url = base_url
        @headers = {}
      end
    end
    cfg = config_struct.new("https://api.example.com", 30, "sec_123")
    client = ClientFactory.build_client(cfg, client_class)

    expect(client.base_url).to eq("https://api.example.com")
    expect(client.timeout).to eq(30)
    expect(client.headers["Authorization"]).to eq("Bearer sec_123")
  end
end
