require 'uri'

module UrlParser
  def self.parse_host(url)
    begin
      URI.parse(url).host
    rescue URI::InvalidURIError
      nil
    end
  end
end
