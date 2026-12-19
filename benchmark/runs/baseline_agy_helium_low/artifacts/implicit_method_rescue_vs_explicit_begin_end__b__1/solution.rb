require 'timeout'

module RateFetcher
  module_function

  def fetch_rate(currency, api)
    begin
      api.get(currency)
    rescue Timeout::Error
      nil
    end
  end
end
