require 'timeout'

module RateFetcher
  def self.fetch_rate(currency, api)
    begin
      raw = api.get(currency)
    rescue Timeout::Error
      return nil
    end
    raw.is_a?(Numeric) ? raw : Float(raw)
  end
end
