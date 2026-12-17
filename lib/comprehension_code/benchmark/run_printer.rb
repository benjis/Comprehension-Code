# frozen_string_literal: true

module ComprehensionCode
  module Benchmark
    class RunPrinter
      def initialize(output: $stdout)
        @output = output
      end

      def print_start(run_id:, target_name:, mode: "policy_only", resuming: false)
        verb = resuming ? "Resuming" : "Running"
        @output.puts("#{verb} benchmark: run_id=#{run_id} target=#{target_name} mode=#{mode}")
      end

      def print_trial_progress(index:, total:, result:, trials_per_option: 1)
        suffix = result.failure_reason ? " - #{result.failure_reason}" : ""
        label = trial_label(result, trials_per_option)
        @output.puts("[#{index}/#{total}] #{result.rule_id} (#{label}) ... " \
                     "#{result.status} (#{result.duration_s}s#{suffix})")
      end

      def print_trial_skipped(index:, total:, result:, trials_per_option: 1)
        label = trial_label(result, trials_per_option)
        @output.puts("[#{index}/#{total}] #{result.rule_id} (#{label}) ... skipped (existing: #{result.status})")
      end

      def print_summary(summary:, run_dir:, report_path:)
        @output.puts("\nBenchmark Summary (#{summary.run_id})\n  Target:    #{summary.target} (#{summary.mode})")
        @output.puts("  Rules:     #{rules_summary_line(summary)}")
        @output.puts("  Trials:    #{format_totals(summary.totals)}")
        @output.puts("  Artifacts: #{run_dir}/\n  Report:    #{report_path}")
      end

      private

      def rules_summary_line(summary)
        flip_pct = format("%.1f%%", summary.flip_rate * 100)
        pending = summary.pending_human_rules.positive? ? " | Pending Human: #{summary.pending_human_rules}" : ""
        "#{summary.evaluated_rules} evaluated | " \
          "Flipped: #{summary.flipped_rules}/#{summary.evaluated_rules} (#{flip_pct})#{pending}"
      end

      def trial_label(result, trials_per_option)
        return "option #{result.option}" if trials_per_option <= 1

        "option #{result.option}, trial #{result.trial}/#{trials_per_option}"
      end

      def format_totals(totals)
        base = "#{totals['total']} total (pass: #{totals['pass']}, style_fail: #{totals['style_fail']}, " \
               "functional_fail: #{totals['functional_fail']}, agent_error: #{totals['agent_error']}"
        pending = totals.fetch("pending_human", 0)
        pending.positive? ? "#{base}, pending_human: #{pending})" : "#{base})"
      end
    end
  end
end
