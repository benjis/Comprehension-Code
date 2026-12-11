# frozen_string_literal: true

module ComprehensionCode
  module SchemaValidator
    def validate_non_blank_string(value:, context:, error_class:)
      if value.is_a?(String) && !value.strip.empty?
        value
      else
        raise error_class, "#{context} must be a non-empty String"
      end
    end

    def validate_non_empty_array(value:, context:, error_class:)
      if value.is_a?(Array) && value.any?
        value
      else
        raise error_class, "#{context} must be a non-empty Array"
      end
    end

    def validate_hash(value:, context:, error_class:)
      if value.is_a?(Hash)
        value
      else
        raise error_class, "#{context} must be a Hash"
      end
    end

    def validate_unique_id(id:, seen_ids:, context:, error_class:)
      if seen_ids.include?(id)
        raise error_class, "duplicate identifier '#{id}' at #{context}"
      else
        id
      end
    end

    def freeze_nested(value)
      if value.is_a?(Hash)
        frozen_hash = {}
        value.each { |key, item| frozen_hash[freeze_nested(key)] = freeze_nested(item) }
        frozen_hash.freeze
      elsif value.is_a?(Array)
        value.map { |item| freeze_nested(item) }.freeze
      else
        value.dup.freeze
      end
    end
  end
end
