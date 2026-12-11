# frozen_string_literal: true

module ComprehensionCode
  class RuleOptionBuilder
    include SchemaValidator

    VALID_OPTION_KEYS = %w[a b].freeze
    VALID_RUBOCOP_MODES = %w[builtin partial policy_only].freeze

    def initialize(error_class:)
      @error_class = error_class
    end

    def validate_all(raw_options:, rule_context:)
      validate_hash(value: raw_options, context: "#{rule_context}.options", error_class: @error_class)
      validate_option_keys(raw_options: raw_options, rule_context: rule_context)
      VALID_OPTION_KEYS.each do |key|
        validate_option(key: key, raw_option: raw_options[key], rule_context: rule_context)
      end
    end

    def build_all(raw_options:)
      built = {}
      VALID_OPTION_KEYS.each do |key|
        built[key] = build_option(key: key, raw_option: raw_options[key])
      end
      built.freeze
    end

    private

    def validate_option_keys(raw_options:, rule_context:)
      actual_keys = raw_options.keys.map { |key| key.to_s }.sort
      if actual_keys == VALID_OPTION_KEYS
        true
      else
        raise @error_class, "#{rule_context}.options must contain exactly keys #{VALID_OPTION_KEYS.join(', ')}"
      end
    end

    def validate_option(key:, raw_option:, rule_context:)
      context = "#{rule_context} option '#{key}'"
      validate_hash(value: raw_option, context: context, error_class: @error_class)
      validate_non_blank_string(value: raw_option["label"], context: "#{context}.label", error_class: @error_class)
      validate_non_blank_string(value: raw_option["policy"], context: "#{context}.policy", error_class: @error_class)
      validate_non_blank_string(value: raw_option["code"], context: "#{context}.code", error_class: @error_class)
      validate_rubocop(raw_rubocop: raw_option["rubocop"], context: context)
    end

    def validate_rubocop(raw_rubocop:, context:)
      rubocop_context = "#{context}.rubocop"
      validate_hash(value: raw_rubocop, context: rubocop_context, error_class: @error_class)
      mode = validate_rubocop_mode(mode: raw_rubocop["mode"], context: "#{rubocop_context}.mode")
      validate_rubocop_cops(mode: mode, raw_cops: raw_rubocop["cops"], context: "#{rubocop_context}.cops")
    end

    def validate_rubocop_mode(mode:, context:)
      if VALID_RUBOCOP_MODES.include?(mode)
        mode
      else
        raise @error_class, "#{context} must be one of #{VALID_RUBOCOP_MODES.join(', ')}"
      end
    end

    def validate_rubocop_cops(mode:, raw_cops:, context:)
      validate_hash(value: raw_cops, context: context, error_class: @error_class)
      if mode == "policy_only"
        validate_empty_cops(raw_cops: raw_cops, context: context)
      else
        validate_non_empty_cops(raw_cops: raw_cops, mode: mode, context: context)
      end
    end

    def validate_empty_cops(raw_cops:, context:)
      if raw_cops.empty?
        raw_cops
      else
        raise @error_class, "#{context} must be an empty Hash when mode is 'policy_only'"
      end
    end

    def validate_non_empty_cops(raw_cops:, mode:, context:)
      if raw_cops.empty?
        raise @error_class, "#{context} must be a non-empty Hash when mode is '#{mode}'"
      end

      raw_cops.each do |cop_name, cop_config|
        validate_non_blank_string(value: cop_name, context: "#{context} cop name", error_class: @error_class)
        validate_hash(value: cop_config, context: "#{context}['#{cop_name}']", error_class: @error_class)
      end
    end

    def build_option(key:, raw_option:)
      raw_rubocop = raw_option["rubocop"]
      rubocop = RubocopConfig.new(mode: raw_rubocop["mode"].freeze, cops: freeze_nested(raw_rubocop["cops"]))
      RuleOption.new(
        key: key.freeze,
        label: raw_option["label"].freeze,
        policy: raw_option["policy"].freeze,
        code: raw_option["code"].freeze,
        rubocop: rubocop
      )
    end
  end
end
