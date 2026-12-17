# frozen_string_literal: true

require "timeout"

module RateFetcher
  extend self

  def fetch_rate(currency, api)
    Float(api.get(currency))
  rescue Timeout::Error
    nil
  end
end
