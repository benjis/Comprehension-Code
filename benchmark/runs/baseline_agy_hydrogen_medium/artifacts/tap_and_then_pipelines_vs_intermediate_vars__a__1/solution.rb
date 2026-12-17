# frozen_string_literal: true

module ClientFactory
  extend self

  def build_client(config, client_class)
    client_class.new(config.base_url).tap do |client|
      client.timeout = config.timeout
      client.headers["Authorization"] = "Bearer #{config.token}"
    end
  end
end
