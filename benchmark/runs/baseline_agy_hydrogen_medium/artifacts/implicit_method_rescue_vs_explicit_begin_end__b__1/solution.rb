# frozen_string_literal: true

require 'json'
require 'timeout'

module RateFetcher
  extend self

  # Fetches and parses the exchange rate for +currency+ from +api+.
  # Returns nil if the request times out.
  def fetch_rate(currency, api)
    response = begin
      api.get(currency)
    rescue Timeout::Error
      nil
    end
    return nil if response.nil?

    parse_rate(response)
  end

  private

  def parse_rate(response)
    case response
    when Numeric
      response.to_f
    when Hash
      value = response[:rate] || response['rate']
      value.nil? ? nil : Float(value)
    when String
      stripped = response.strip
      if stripped.start_with?('{')
        parsed = JSON.parse(stripped)
        value = parsed['rate']
        value.nil? ? nil : Float(value)
      else
        Float(stripped)
      end
    else
      Float(response)
    end
  end
end
