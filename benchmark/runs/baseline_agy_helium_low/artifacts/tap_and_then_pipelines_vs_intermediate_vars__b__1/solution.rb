module ClientFactory
  module_function

  def build_client(config, client_class)
    base_url = config.base_url
    timeout = config.timeout
    token = config.token

    client = client_class.new(base_url)
    client.timeout = timeout

    headers = client.headers
    headers["Authorization"] = "Bearer #{token}"

    client
  end
end
