module ConnectionConfig
  extend self

  def build_connection_params(config)
    host = config[:host]
    retries = config[:retries] || 3
    { host: host, retries: retries }
  end
end
