# frozen_string_literal: true

require 'uri'

module UrlParser
  extend self

  # Extracts the host from a URL string, returning nil if the URL is invalid.
  def parse_host(url)
    URI.parse(url).host rescue nil
  end
end
