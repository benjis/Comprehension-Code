# frozen_string_literal: true

module ComprehensionCode
  class ProfileValidator
    LANGUAGE_FORMAT = /\A[a-z0-9_]+\z/
    ALLOWED_CHOICES = %w[a b no_preference].freeze
    PROFILE_VERSION = 1

    def self.validate_language!(language)
      if language.is_a?(String) && LANGUAGE_FORMAT.match?(language)
        nil
      else
        raise ProfileError, "Invalid language: #{language.inspect}"
      end
    end

    def self.validate_profile_data!(data:, expected_language:)
      validate_version!(data["version"])
      validate_profile_language!(actual: data["language"], expected: expected_language)
      validate_updated_at!(data)
      validate_answers!(data["answers"])
    end

    def self.validate_rule_id!(rule_id)
      if rule_id.is_a?(String) && !rule_id.strip.empty?
        nil
      else
        raise ProfileError, "Invalid rule_id: #{rule_id.inspect}"
      end
    end

    def self.validate_choice!(choice)
      if ALLOWED_CHOICES.include?(choice)
        nil
      else
        raise ProfileError, "Invalid choice: #{choice.inspect}"
      end
    end

    def self.validate_catalog_language!(catalog:, expected_language:)
      if catalog.language == expected_language
        nil
      else
        raise ProfileError, "Catalog language #{catalog.language.inspect} does not match #{expected_language.inspect}"
      end
    end

    class << self
      private

      def validate_version!(version)
        if version == PROFILE_VERSION
          nil
        else
          raise ProfileError, "Unsupported profile version: #{version.inspect}"
        end
      end

      def validate_profile_language!(actual:, expected:)
        if actual == expected
          nil
        else
          raise ProfileError, "Profile language #{actual.inspect} does not match #{expected.inspect}"
        end
      end

      def validate_updated_at!(data)
        if data.key?("updated_at")
          value = data["updated_at"]
          valid_string = value.is_a?(String) && !value.strip.empty?
          raise ProfileError, "Invalid updated_at value" if !valid_string
        end
      end

      def validate_answers!(answers)
        raise ProfileError, "Profile answers must be a Hash" if !answers.is_a?(Hash)

        answers.each do |rule_id, choice|
          validate_rule_id!(rule_id)
          validate_choice!(choice)
        end
      end
    end
  end
end
