module TagNormalizer
  def self.normalize_tags(tags)
    result = tags.map(&:dup)
    result.each do |tag|
      tag.strip!
      tag.downcase!
    end
    result.uniq!
    result
  end
end
