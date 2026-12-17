# frozen_string_literal: true

require "prism"

module ComprehensionCode
  module Benchmark
    class PrismGrader
      def initialize(registry: PrismCheckRegistry.new)
        @registry = registry
      end

      def call(solution_path:, rule_id:, option:)
        return unreadable_result(solution_path) unless File.readable?(solution_path)

        parse_result = Prism.parse_file(solution_path)
        return parse_error_result(parse_result) if parse_result.failure?

        @registry.evaluate(rule_id: rule_id, option: option, parse_result: parse_result)
      end

      private

      def unreadable_result(path)
        GradeResult.new(status: "style_fail", offenses_count: 1, failure_reason: "Solution file not readable: #{path}")
      end

      def parse_error_result(parse_result)
        messages = parse_result.errors.map(&:message).join("; ")
        GradeResult.new(
          status: "style_fail",
          offenses_count: parse_result.errors.size,
          failure_reason: "Prism parse error: #{messages}"
        )
      end
    end
  end
end
