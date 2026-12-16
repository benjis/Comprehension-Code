# frozen_string_literal: true

require "open3"

module ComprehensionCode
  module Benchmark
    class GateResult
      attr_reader :passed, :failure_reason, :output

      def initialize(passed:, failure_reason:, output:)
        @passed = passed
        @failure_reason = failure_reason
        @output = output
      end
    end

    class FunctionalGate
      DEFAULT_SPECS_DIR = File.expand_path("../../../benchmark/specs", __dir__)

      attr_reader :specs_dir

      def initialize(specs_dir: DEFAULT_SPECS_DIR)
        @specs_dir = specs_dir
      end

      def spec_path!(rule_id)
        path = File.join(@specs_dir, "#{rule_id}_spec.rb")
        unless File.file?(path)
          raise CommandError, "Functional gate spec not found: #{path}"
        end

        path
      end

      def call(rule_id:, solution_path:)
        spec = spec_path!(rule_id)
        stdout, stderr, status = Open3.capture3(
          { "SOLUTION_PATH" => solution_path },
          "bundle", "exec", "rspec", "--format", "documentation", spec
        )
        combined = "#{stdout}\n#{stderr}".strip
        return GateResult.new(passed: true, failure_reason: nil, output: combined) if status.success?

        GateResult.new(passed: false, failure_reason: extract_failure(combined), output: combined)
      end

      private

      def extract_failure(output)
        lines = output.lines.map(&:strip).reject(&:empty?)
        summary = lines.last(5).join(" | ")
        summary.empty? ? "RSpec functional gate failed" : summary
      end
    end
  end
end
