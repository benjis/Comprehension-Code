module TagNormalizer
  def self.normalize_tags(tags)
    tags.map! { |tag| tag.strip.downcase }
    tags.uniq!
    tags
  end
end
