module TagNormalizer
  extend self

  def normalize_tags(tags)
    result = tags.map(&:dup)
    result.map! do |tag|
      tag.strip!
      tag.downcase!
      tag
    end
    result.uniq!
    result
  end
end
