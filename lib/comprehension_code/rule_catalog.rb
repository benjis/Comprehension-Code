# frozen_string_literal: true

module ComprehensionCode
  class RuleCatalog
    class ValidationError < StandardError; end

    def self.load(path)
      RuleCatalogLoader.new(path: path, error_class: ValidationError).load
    end

    def initialize(version:, language:, categories:, rules:)
      @version = version
      @language = language.dup.freeze
      @categories = categories.dup.freeze
      @rules = rules.dup.freeze
      @rules_by_id = build_rules_index(@rules)
    end

    attr_reader :version, :language, :categories, :rules

    def find_rule(rule_id)
      @rules_by_id[rule_id]
    end

    def find_category(category_id)
      @categories.find { |category| category.id == category_id }
    end

    def find_rules_by_category(category_id)
      @rules.select { |rule| rule.category == category_id }.freeze
    end

    def rule_ids
      @rules.map { |rule| rule.rule_id }.freeze
    end

    private

    def build_rules_index(rules)
      index = {}
      rules.each { |rule| index[rule.rule_id] = rule }
      index.freeze
    end
  end
end
