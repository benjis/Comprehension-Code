# frozen_string_literal: true

module ComprehensionCode
  module Benchmark
    class CompositeGrader
      def initialize(rubocop_grader: RubocopGrader.new, prism_grader: PrismGrader.new)
        @rubocop_grader = rubocop_grader
        @prism_grader = prism_grader
      end

      def call(solution_path:, rule_id:, option:, rubocop_config:)
        rubocop_res = @rubocop_grader.call(solution_path: solution_path, rubocop_config: rubocop_config)
        return rubocop_res unless rubocop_res.status == "pass"

        @prism_grader.call(solution_path: solution_path, rule_id: rule_id, option: option)
      end
    end
  end
end
