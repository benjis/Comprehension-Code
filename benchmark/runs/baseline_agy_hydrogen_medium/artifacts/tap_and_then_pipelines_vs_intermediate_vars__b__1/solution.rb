module ClientFactory
  extend self

  # Builds and configures a client instance from the given config and class.
  def build_client(config, client_class)
    client = client_class.new(config.base_url)
    client.timeout = config.timeout

    headers = client.headers
    headers["Authorization"] = "Bearer #{config.token}"

    client
  end
end
