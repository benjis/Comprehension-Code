# frozen_string_literal: true

module ComprehensionCode
  class RubocopCompilationError < StandardError; end
  class RubocopConfigConflictError < RubocopCompilationError; end

  class RubocopConfigMerger
    ACTIVE_MODES = %w[builtin partial].freeze
    ANSWER_CHOICES = %w[a b].freeze
    MergeContext = Data.define(:cop_name, :rule_id, :path)

    def initialize(catalog:, profile:)
      @catalog = catalog
      @profile = profile
    end

    def merge
      merged = {}
      origins = {}
      active_entries.each { |entry| merge_cops(merged: merged, origins: origins, entry: entry) }
      merged
    end

    private

    def active_entries
      @catalog.rules.filter_map do |rule|
        choice = @profile.choice_for(rule.rule_id)
        option = ANSWER_CHOICES.include?(choice) ? rule.options[choice] : nil
        { rule_id: rule.rule_id, cops: option.rubocop.cops } if option && ACTIVE_MODES.include?(option.rubocop.mode)
      end
    end

    def merge_cops(merged:, origins:, entry:)
      entry[:cops].each do |cop_name, params|
        context = MergeContext.new(cop_name: cop_name, rule_id: entry[:rule_id], path: [])
        merge_cop(merged: merged, origins: origins, params: params, context: context)
      end
    end

    def merge_cop(merged:, origins:, params:, context:)
      if merged.key?(context.cop_name)
        merge_hash(
          target: merged[context.cop_name], source: params,
          origins: origins[context.cop_name], context: context
        )
      else
        merged[context.cop_name] = deep_dup(params)
        origins[context.cop_name] = build_origin_tree(value: params, rule_id: context.rule_id)
      end
    end

    def merge_hash(target:, source:, origins:, context:)
      source.each do |key, value|
        merge_entry(target: target, key: key, value: value, origins: origins, context: context)
      end
    end

    def merge_entry(target:, key:, value:, origins:, context:)
      if target.key?(key)
        merge_existing(target: target, key: key, value: value, origins: origins, context: context)
      else
        target[key] = deep_dup(value)
        origins[key] = build_origin_tree(value: value, rule_id: context.rule_id)
      end
    end

    def merge_existing(target:, key:, value:, origins:, context:)
      existing = target[key]
      child_context = MergeContext.new(cop_name: context.cop_name, rule_id: context.rule_id, path: context.path + [key])
      if existing.is_a?(Hash) && value.is_a?(Hash)
        merge_hash(target: existing, source: value, origins: origins[key], context: child_context)
      elsif existing != value
        raise_conflict_error(origin: origins[key], context: child_context)
      end
    end

    def raise_conflict_error(origin:, context:)
      existing_rule = extract_origin_rule_id(origin)
      raise RubocopConfigConflictError,
            "Conflict on #{context.cop_name}.#{context.path.join('.')} " \
            "between rules #{existing_rule} and #{context.rule_id}"
    end

    def extract_origin_rule_id(origin_node)
      origin_node.is_a?(Hash) ? extract_origin_rule_id(origin_node.values.first) : origin_node
    end

    def build_origin_tree(value:, rule_id:)
      value.is_a?(Hash) ? value.transform_values { |child| build_origin_tree(value: child, rule_id: rule_id) } : rule_id
    end

    def deep_dup(value)
      if value.is_a?(Hash)
        value.transform_values { |child| deep_dup(child) }
      elsif value.is_a?(Array)
        value.map { |item| deep_dup(item) }
      else
        value
      end
    end
  end
end
