require 'uri'

module UrlParser
  def self.parse_host(url)
    URI.parse(url).host rescue nil
  end
end
