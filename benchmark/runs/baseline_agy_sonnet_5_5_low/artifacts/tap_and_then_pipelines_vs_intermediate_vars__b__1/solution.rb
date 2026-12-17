module ClientFactory
  def self.build_client(config, client_class)
    client = client_class.new(config.base_url)
    client.timeout = config.timeout
    auth_header = "Bearer #{config.token}"
    client.headers["Authorization"] = auth_header
    client
  end
end
