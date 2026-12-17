# frozen_string_literal: true

module ComprehensionCode
  module Benchmark
    class ReviewCommand
      def initialize(run_id:, runs_dir: RunCommand::DEFAULT_RUNS_DIR,
                     probes_path: RunCommand::DEFAULT_PROBES_PATH,
                     input: $stdin, output: $stdout)
        @run_id = run_id
        @runs_dir = runs_dir
        @probes_path = probes_path
        @input = input
        @output = output
      end

      def call
        store = RunStore.new(run_dir: File.join(@runs_dir, @run_id.to_s))
        manifest = store.load_manifest!
        probes = ProbeCatalog.load(@probes_path)
        trials_map = store.load_trials
        pending = sorted_pending(trials_map)
        return handle_empty_pending(manifest, trials_map) if pending.empty?

        review_loop(pending, probes, store, trials_map)
        regenerate_and_print(manifest, store, trials_map)
      end

      private

      def sorted_pending(trials_map)
        trials_map.values
                  .select { |t| t.status == "pending_human" }
                  .sort_by { |t| [t.rule_id, t.option, t.trial] }
      end

      def handle_empty_pending(manifest, trials_map)
        @output.puts("No pending_human trials to review for run '#{@run_id}'.")
        RunSummary.build(
          run_id: @run_id, target: manifest.fetch("target"),
          mode: manifest.fetch("mode"), trials: trials_map.values
        )
      end

      def review_loop(pending, probes, store, trials_map)
        pending.each_with_index do |trial, idx|
          display_trial(trial, idx + 1, pending.size, probes, store.run_dir)
          decision = prompt_decision
          break if decision == "q"

          apply_decision(decision, trial, store, trials_map)
        end
      end

      def display_trial(trial, index, total, probes, run_dir)
        check = probes.find!(trial.rule_id).option(trial.option).check
        code = read_archived_solution(run_dir, trial)
        @output.puts("\n[#{index}/#{total}] #{trial.rule_id} (option #{trial.option}, trial #{trial.trial})")
        @output.puts("Check: #{check}")
        @output.puts("--- solution.rb ---\n#{code}\n-------------------")
      end

      def read_archived_solution(run_dir, trial)
        rel = trial.artifacts&.fetch("solution", nil)
        return "(no solution.rb archived)" if rel.nil?

        path = File.join(run_dir, rel)
        File.file?(path) ? File.read(path).rstrip : "(missing #{rel})"
      end

      def prompt_decision
        loop do
          @output.print("Decision [p: pass, f: style_fail, s: skip, q: quit]: ")
          raw = @input.gets
          return "q" if raw.nil?

          choice = raw.strip.downcase
          return choice if %w[p f s q].include?(choice)

          @output.puts("Invalid input '#{choice}'. Enter p, f, s, or q.")
        end
      end

      def apply_decision(decision, trial, store, trials_map)
        return if decision == "s"

        status = decision == "p" ? "pass" : "style_fail"
        reason = decision == "p" ? nil : "Human review: did not satisfy criteria"
        updated = store.update_trial_status(trial, status: status, failure_reason: reason)
        trials_map[[updated.rule_id, updated.option, updated.trial]] = updated
        @output.puts("  -> Recorded: #{status}")
      end

      def regenerate_and_print(manifest, store, trials_map)
        summary = RunSummary.build(
          run_id: @run_id, target: manifest.fetch("target"),
          mode: manifest.fetch("mode"), trials: trials_map.values
        )
        reports = store.write_reports(summary)
        print_updated(summary, reports[:report_path])
        summary
      end

      def print_updated(summary, report_path)
        flip_pct = format("%.1f%%", summary.flip_rate * 100)
        @output.puts("\nUpdated Summary (#{summary.run_id})")
        @output.puts("  Rules:   #{summary.evaluated_rules} evaluated | " \
                     "Flipped: #{summary.flipped_rules}/#{summary.evaluated_rules} (#{flip_pct}) | " \
                     "Pending Human: #{summary.pending_human_rules}")
        @output.puts("  Report:  #{report_path}")
      end
    end
  end
end
