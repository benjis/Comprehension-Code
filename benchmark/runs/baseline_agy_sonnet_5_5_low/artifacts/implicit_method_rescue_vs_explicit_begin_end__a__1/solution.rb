require 'timeout'

module RateFetcher
  def self.fetch_rate(currency, api)
    Float(api.get(currency))
  rescue Timeout::Error
    nil
  end
end
