module TagNormalizer
  extend self

  # Normalizes an array of tag strings by stripping whitespace,
  # lowercasing, and removing duplicates without mutating the input.
  def normalize_tags(tags)
    tags.map { |tag| tag.strip.downcase }.uniq
  end
end
