# frozen_string_literal: true

module ComprehensionCode
  module Benchmark
    class ComplianceGrader
      def initialize(registry: PrismCheckRegistry.new, rubocop_grader: RubocopGrader.new)
        @registry = registry
        @rubocop_grader = rubocop_grader
        @prism_grader = PrismGrader.new(registry: registry)
        @composite_grader = CompositeGrader.new(rubocop_grader: rubocop_grader, prism_grader: @prism_grader)
      end

      def validate_supported!(probe)
        %w[a b].each do |opt_key|
          validate_option_supported!(probe.rule_id, opt_key, probe.option(opt_key))
        end
        probe
      end

      def call(solution_path:, rule_id:, option:, probe_option:, rule_option:)
        if probe_option.grader == "human"
          return GradeResult.new(status: "pending_human", offenses_count: 0, failure_reason: nil)
        end

        if probe_option.grader == "prism"
          return @prism_grader.call(solution_path: solution_path, rule_id: rule_id, option: option)
        end

        grade_rubocop_or_composite(solution_path, rule_id, option, rule_option.rubocop)
      end

      private

      def validate_option_supported!(rule_id, opt_key, probe_opt)
        grader_type = probe_opt&.grader
        return if %w[rubocop human].include?(grader_type)
        return if grader_type == "prism" && @registry.registered?(rule_id, opt_key)

        raise CommandError, "Unsupported grader '#{grader_type}' for rule '#{rule_id}' (option #{opt_key})"
      end

      def grade_rubocop_or_composite(solution_path, rule_id, option, rubocop_config)
        if @registry.registered?(rule_id, option)
          return @composite_grader.call(
            solution_path: solution_path, rule_id: rule_id, option: option, rubocop_config: rubocop_config
          )
        end

        @rubocop_grader.call(solution_path: solution_path, rubocop_config: rubocop_config)
      end
    end
  end
end
