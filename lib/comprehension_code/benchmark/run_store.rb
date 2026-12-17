# frozen_string_literal: true

require "fileutils"
require "json"
require "tempfile"

module ComprehensionCode
  module Benchmark
    class TrialResult
      attr_reader :rule_id, :option, :trial, :status, :duration_s, :failure_reason,
                  :solution_path, :stdout, :stderr

      def initialize(attrs)
        @rule_id = attrs.fetch(:rule_id)
        @option = attrs.fetch(:option)
        @trial = attrs.fetch(:trial)
        @status = attrs.fetch(:status)
        @duration_s = attrs.fetch(:duration_s)
        @failure_reason = attrs[:failure_reason]
        @solution_path = attrs[:solution_path]
        @stdout = attrs[:stdout]
        @stderr = attrs[:stderr]
      end
    end

    class RunSummary
      class << self
        def build(run_id:, target:, mode:, trials:)
          totals = compute_totals(trials)
          rules = compute_rules(trials)
          flipped_rules = rules.count { |rule| rule[:flipped] }
          flip_rate = rules.empty? ? 0.0 : (flipped_rules.to_f / rules.size).round(4)
          new(
            run_id: run_id, target: target, mode: mode, evaluated_rules: rules.size,
            flipped_rules: flipped_rules, flip_rate: flip_rate, totals: totals, rules: rules
          )
        end

        private

        def compute_totals(trials)
          counts = { "total" => trials.size, "pass" => 0, "style_fail" => 0,
                     "functional_fail" => 0, "agent_error" => 0, "pending_human" => 0 }
          trials.each { |trial| counts[trial.status] = counts.fetch(trial.status, 0) + 1 }
          counts
        end

        def compute_rules(trials)
          trials.group_by(&:rule_id).map { |rule_id, rule_trials| summarize_rule(rule_id, rule_trials) }
        end

        def summarize_rule(rule_id, rule_trials)
          rate_a = option_pass_rate(rule_trials, "a")
          rate_b = option_pass_rate(rule_trials, "b")
          failures = rule_trials.reject { |t| t.status == "pass" }.map do |t|
            { option: t.option, trial: t.trial, status: t.status, reason: t.failure_reason }
          end
          {
            rule_id: rule_id, option_a_pass_rate: rate_a, option_b_pass_rate: rate_b,
            flipped: all_passed?(rule_trials, "a") && all_passed?(rule_trials, "b"), failures: failures
          }
        end

        def all_passed?(rule_trials, option)
          subset = rule_trials.select { |trial| trial.option == option }
          !subset.empty? && subset.all? { |trial| trial.status == "pass" }
        end

        def option_pass_rate(rule_trials, option)
          subset = rule_trials.select { |trial| trial.option == option }
          return 0.0 if subset.empty?

          (subset.count { |trial| trial.status == "pass" }.to_f / subset.size).round(4)
        end
      end

      attr_reader :run_id, :target, :mode, :evaluated_rules, :flipped_rules, :flip_rate, :totals, :rules

      def initialize(attrs)
        @run_id = attrs.fetch(:run_id)
        @target = attrs.fetch(:target)
        @mode = attrs.fetch(:mode)
        @evaluated_rules = attrs.fetch(:evaluated_rules)
        @flipped_rules = attrs.fetch(:flipped_rules)
        @flip_rate = attrs.fetch(:flip_rate)
        @totals = attrs.fetch(:totals)
        @rules = attrs.fetch(:rules)
      end

      def to_h
        {
          run_id: @run_id, target: @target, mode: @mode, evaluated_rules: @evaluated_rules,
          flipped_rules: @flipped_rules, flip_rate: @flip_rate, totals: @totals, rules: @rules
        }
      end

      def to_markdown
        rows = @rules.map { |rule| format_markdown_row(rule) }
        flip_pct = format("%.1f%%", @flip_rate * 100)
        <<~MARKDOWN
          # Benchmark Report: #{@run_id}

          - **Target**: `#{@target}`
          - **Mode**: `#{@mode}`
          - **Evaluated Rules**: #{@evaluated_rules}
          - **Flipped Rules**: #{@flipped_rules}/#{@evaluated_rules} (#{flip_pct})

          | Rule ID | Option A | Option B | Flipped | Failure Reasons |
          | --- | --- | --- | --- | --- |
          #{rows.join("\n")}
        MARKDOWN
      end

      private

      def format_markdown_row(rule)
        rate_a = format("%.1f%%", rule[:option_a_pass_rate] * 100)
        rate_b = format("%.1f%%", rule[:option_b_pass_rate] * 100)
        reasons = rule[:failures].map { |f| "#{f[:option]}:#{f[:status]}(#{f[:reason]})" }.join("; ")
        "| `#{rule[:rule_id]}` | #{rate_a} | #{rate_b} | #{rule[:flipped]} | #{reasons} |"
      end
    end

    class RunStore
      attr_reader :run_dir

      def initialize(run_dir:)
        @run_dir = run_dir
      end

      def save_manifest(manifest)
        path = File.join(@run_dir, "run.json")
        atomic_write(path, "#{JSON.pretty_generate(manifest)}\n")
        path
      end

      def load_manifest!
        path = File.join(@run_dir, "run.json")
        raise CommandError, "Run manifest not found: #{path}" unless File.file?(path)

        JSON.parse(File.read(path))
      rescue JSON::ParserError => e
        raise CommandError, "Malformed run manifest (#{path}): #{e.message}"
      end

      def load_trials
        trials_dir = File.join(@run_dir, "trials")
        return {} unless Dir.exist?(trials_dir)

        results = {}
        Dir.glob(File.join(trials_dir, "*.json")).each do |file|
          trial = parse_trial_file(file)
          results[[trial.rule_id, trial.option, trial.trial]] = trial
        end
        results
      end

      def save_trial(trial_result)
        key = "#{trial_result.rule_id}__#{trial_result.option}__#{trial_result.trial}"
        artifacts = archive_artifacts(key, trial_result)
        payload = build_trial_payload(trial_result, artifacts)
        trial_path = File.join(@run_dir, "trials", "#{key}.json")
        atomic_write(trial_path, "#{JSON.pretty_generate(payload)}\n")
        trial_path
      end

      def write_reports(run_summary)
        summary_path = File.join(@run_dir, "summary.json")
        report_path = File.join(@run_dir, "report.md")
        atomic_write(summary_path, "#{JSON.pretty_generate(run_summary.to_h)}\n")
        atomic_write(report_path, run_summary.to_markdown)
        { summary_path: summary_path, report_path: report_path }
      end

      private

      def parse_trial_file(path)
        data = JSON.parse(File.read(path))
        TrialResult.new(
          rule_id: data.fetch("rule_id"), option: data.fetch("option"), trial: data.fetch("trial"),
          status: data.fetch("status"), duration_s: data.fetch("duration_s"),
          failure_reason: data["failure_reason"]
        )
      end

      def archive_artifacts(key, trial_result)
        rel_dir = File.join("artifacts", key)
        abs_dir = File.join(@run_dir, rel_dir)
        FileUtils.mkdir_p(abs_dir)
        solution_rel = copy_solution(trial_result.solution_path, abs_dir, rel_dir)
        atomic_write(File.join(abs_dir, "stdout.log"), trial_result.stdout.to_s)
        atomic_write(File.join(abs_dir, "stderr.log"), trial_result.stderr.to_s)
        { solution: solution_rel, stdout: File.join(rel_dir, "stdout.log"), stderr: File.join(rel_dir, "stderr.log") }
      end

      def copy_solution(solution_path, abs_dir, rel_dir)
        return nil if solution_path.nil? || !File.file?(solution_path)

        atomic_write(File.join(abs_dir, "solution.rb"), File.read(solution_path))
        File.join(rel_dir, "solution.rb")
      end

      def build_trial_payload(trial_result, artifacts)
        {
          rule_id: trial_result.rule_id, option: trial_result.option, trial: trial_result.trial,
          status: trial_result.status, duration_s: trial_result.duration_s,
          failure_reason: trial_result.failure_reason, artifacts: artifacts
        }
      end

      def atomic_write(path, content)
        dir = File.dirname(path)
        FileUtils.mkdir_p(dir)
        Tempfile.create([".tmp-", File.basename(path)], dir) do |tmp|
          tmp.write(content)
          tmp.flush
          File.rename(tmp.path, path)
        end
      end
    end
  end
end
