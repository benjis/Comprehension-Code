require "uri"

module UrlParser
  extend self

  # Parses the host from a URL string, returning nil if the URL is invalid.
  def parse_host(url)
    URI.parse(url).host
  rescue URI::InvalidURIError
    nil
  end
end
