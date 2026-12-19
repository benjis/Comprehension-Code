# frozen_string_literal: true

module TagNormalizer
  module_function

  def normalize_tags(tags)
    tags.map { |tag| tag.strip.downcase }.uniq
  end
end
