# frozen_string_literal: true

module ConnectionConfig
  module_function

  def build_connection_params(config)
    host = config.fetch(:host)
    retries = config.fetch(:retries, 3)

    { host: host, retries: retries }
  end
end
