# frozen_string_literal: true

require "yaml"

module ComprehensionCode
  class RuleCatalogLoader
    include SchemaValidator

    def initialize(path:, error_class:)
      @path = path
      @error_class = error_class
    end

    def load
      validate_yaml_file
      payload = parse_yaml_file
      validate_yaml_content(payload)

      categories = build_categories(payload["categories"])
      rules = build_rules(raw_rules: payload["rules"], categories: categories)
      build_catalog(payload: payload, categories: categories, rules: rules)
    end

    private

    def validate_yaml_file
      if !@path.is_a?(String) || @path.strip.empty?
        raise @error_class, "catalog path must be a non-empty String"
      end
      if !File.file?(@path)
        raise @error_class, "catalog file not found at '#{@path}'"
      end
    end

    def parse_yaml_file
      YAML.safe_load_file(@path, permitted_classes: [], aliases: false)
    rescue Psych::Exception => e
      raise @error_class, "invalid YAML in '#{@path}': #{e.message}"
    rescue SystemCallError => e
      raise @error_class, "unable to read catalog file '#{@path}': #{e.message}"
    end

    def validate_yaml_content(payload)
      validate_top_level_hash(payload)
      validate_version(payload["version"])
      validate_non_blank_string(value: payload["language"], context: "top-level 'language'",
                                error_class: @error_class)
      validate_categories(payload["categories"])
    end

    def validate_top_level_hash(parsed)
      if parsed.is_a?(Hash)
        parsed
      else
        raise @error_class, "top-level YAML node in '#{@path}' must be a Hash"
      end
    end

    def validate_version(version)
      if version.is_a?(Integer) && version.positive?
        version
      else
        raise @error_class, "top-level 'version' must be a positive Integer"
      end
    end

    def validate_categories(raw_categories)
      validate_non_empty_array(value: raw_categories, context: "top-level 'categories'", error_class: @error_class)
      seen_ids = []
      raw_categories.each_with_index do |raw_category, index|
        validate_category(raw_category: raw_category, index: index, seen_ids: seen_ids)
        seen_ids << raw_category["id"]
      end
    end

    def validate_category(raw_category:, index:, seen_ids:)
      context = "categories[#{index}]"
      validate_hash(value: raw_category, context: context, error_class: @error_class)
      id = validate_non_blank_string(value: raw_category["id"], context: "#{context}.id", error_class: @error_class)
      validate_unique_id(id: id, seen_ids: seen_ids, context: "#{context}.id", error_class: @error_class)
      validate_non_blank_string(value: raw_category["name"], context: "#{context}.name", error_class: @error_class)
    end

    def build_categories(raw_categories)
      raw_categories.map do |raw_category|
        Category.new(id: raw_category["id"].freeze, name: raw_category["name"].freeze)
      end.freeze
    end

    def build_rules(raw_rules:, categories:)
      category_ids = categories.map { |category| category.id }
      RuleBuilder.new(category_ids: category_ids, error_class: @error_class).build_all(raw_rules)
    end

    def build_catalog(payload:, categories:, rules:)
      RuleCatalog.new(
        version: payload["version"],
        language: payload["language"],
        categories: categories,
        rules: rules
      )
    end
  end
end
