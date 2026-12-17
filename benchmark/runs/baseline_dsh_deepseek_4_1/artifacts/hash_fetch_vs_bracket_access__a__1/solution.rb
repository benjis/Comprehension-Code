module ConnectionConfig
  def self.build_connection_params(config)
    host = config.fetch(:host)
    retries = config.fetch(:retries, 3)

    { host: host, retries: retries }
  end
end
