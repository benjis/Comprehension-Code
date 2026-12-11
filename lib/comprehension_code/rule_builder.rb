# frozen_string_literal: true

module ComprehensionCode
  class RuleBuilder
    include SchemaValidator

    def initialize(category_ids:, error_class:)
      @category_ids = category_ids
      @error_class = error_class
      @option_builder = RuleOptionBuilder.new(error_class: error_class)
    end

    def build_all(raw_rules)
      validate_rules(raw_rules)

      raw_rules.map { |raw_rule| build_rule(raw_rule) }.freeze
    end

    private

    def validate_rules(raw_rules)
      validate_non_empty_array(value: raw_rules, context: "top-level 'rules'", error_class: @error_class)
      seen_ids = []
      raw_rules.each_with_index do |raw_rule, index|
        validate_rule(raw_rule: raw_rule, index: index, seen_ids: seen_ids)
        seen_ids << raw_rule["rule_id"]
      end
    end

    def validate_rule(raw_rule:, index:, seen_ids:)
      context = "rules[#{index}]"
      validate_hash(value: raw_rule, context: context, error_class: @error_class)
      rule_id = validate_rule_id(raw_rule: raw_rule, seen_ids: seen_ids, context: context)
      rule_context = "rule '#{rule_id}' (#{context})"
      validate_rule_category(raw_category: raw_rule["category"], context: rule_context)
      validate_non_blank_string(value: raw_rule["title"], context: "#{rule_context}.title", error_class: @error_class)
      @option_builder.validate_all(raw_options: raw_rule["options"], rule_context: rule_context)
    end

    def validate_rule_id(raw_rule:, seen_ids:, context:)
      rule_id = validate_non_blank_string(value: raw_rule["rule_id"], context: "#{context}.rule_id",
                                          error_class: @error_class)
      validate_unique_id(id: rule_id, seen_ids: seen_ids, context: "#{context}.rule_id", error_class: @error_class)
    end

    def validate_rule_category(raw_category:, context:)
      category = validate_non_blank_string(value: raw_category, context: "#{context}.category",
                                           error_class: @error_class)
      if @category_ids.include?(category)
        category
      else
        raise @error_class, "#{context}.category '#{category}' is not declared in top-level categories"
      end
    end

    def build_rule(raw_rule)
      Rule.new(
        rule_id: raw_rule["rule_id"].freeze,
        category: raw_rule["category"].freeze,
        title: raw_rule["title"].freeze,
        options: @option_builder.build_all(raw_options: raw_rule["options"])
      )
    end
  end
end
