require "timeout"

module RateFetcher
  def self.fetch_rate(currency, api)
    begin
      api.get(currency)
    rescue Timeout::Error
      nil
    end
  end
end
