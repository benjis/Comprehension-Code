# frozen_string_literal: true

module ComprehensionCode
  module Benchmark
    class RunPrinter
      def initialize(output: $stdout)
        @output = output
      end

      def print_start(run_id:, target_name:)
        @output.puts("Running benchmark: run_id=#{run_id} target=#{target_name} mode=policy_only")
      end

      def print_trial_progress(index:, total:, result:)
        suffix = result.failure_reason ? " - #{result.failure_reason}" : ""
        @output.puts("[#{index}/#{total}] #{result.rule_id} " \
                     "(option #{result.option}) ... #{result.status} (#{result.duration_s}s#{suffix})")
      end

      def print_summary(summary:, run_dir:, report_path:)
        flip_pct = format("%.1f%%", summary.flip_rate * 100)
        @output.puts("\nBenchmark Summary (#{summary.run_id})\n  Target:    #{summary.target} (#{summary.mode})")
        @output.puts("  Rules:     #{summary.evaluated_rules} evaluated | " \
                     "Flipped: #{summary.flipped_rules}/#{summary.evaluated_rules} (#{flip_pct})")
        @output.puts("  Trials:    #{format_totals(summary.totals)}")
        @output.puts("  Artifacts: #{run_dir}/\n  Report:    #{report_path}")
      end

      private

      def format_totals(totals)
        "#{totals['total']} total (pass: #{totals['pass']}, style_fail: #{totals['style_fail']}, " \
          "functional_fail: #{totals['functional_fail']}, agent_error: #{totals['agent_error']})"
      end
    end
  end
end
