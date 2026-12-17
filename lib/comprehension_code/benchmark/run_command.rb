# frozen_string_literal: true

module ComprehensionCode
  module Benchmark
    class RunCommand
      DEFAULT_TARGETS_PATH = File.expand_path("../../../benchmark/targets.yml", __dir__)
      DEFAULT_CATALOG_PATH = File.expand_path("../../../data/rules/ruby_v1.yml", __dir__)
      DEFAULT_PROBES_PATH = File.expand_path("../../../data/rules/probes_ruby_v1.yml", __dir__)
      DEFAULT_RUNS_DIR = File.expand_path("../../../benchmark/runs", __dir__)
      OPTIONS = %w[a b].freeze

      def initialize(options = {})
        @opts = options
        @paths = default_paths.merge(options.slice(:targets_path, :catalog_path, :probes_path, :specs_dir, :runs_dir))
        @printer = RunPrinter.new(output: options.fetch(:output, $stdout))
        @grader = options.fetch(:grader, ComplianceGrader.new)
      end

      def call
        ctx = RunPlanner.new(options: @opts, paths: @paths, grader: @grader).plan!
        print_start(ctx[:run_id])
        trials = execute_slots(ctx)
        finalize_run(ctx, trials)
      end

      private

      def target_name = @opts[:target_name]
      def with_rubocop? = @opts.fetch(:with_rubocop, false) == true
      def mode_name = with_rubocop? ? "with_rubocop" : "policy_only"
      def resuming? = !@opts[:resume_run_id].nil? && !@opts[:resume_run_id].to_s.strip.empty?
      def retry_errors? = @opts.fetch(:retry_errors, false) == true

      def default_paths
        { targets_path: DEFAULT_TARGETS_PATH, catalog_path: DEFAULT_CATALOG_PATH,
          probes_path: DEFAULT_PROBES_PATH, specs_dir: FunctionalGate::DEFAULT_SPECS_DIR, runs_dir: DEFAULT_RUNS_DIR }
      end

      def print_start(run_id)
        @printer.print_start(run_id: run_id, target_name: target_name, mode: mode_name, resuming: resuming?)
      end

      def finalize_run(ctx, trials)
        summary = RunSummary.build(run_id: ctx[:run_id], target: target_name, mode: mode_name, trials: trials)
        reports = ctx[:store].write_reports(summary)
        @printer.print_summary(summary: summary, run_dir: ctx[:store].run_dir, report_path: reports[:report_path])
        summary
      end

      def execute_slots(ctx)
        executor = TrialExecutor.new(
          target: ctx[:target], timeout: @opts.fetch(:timeout, 120),
          gate: ctx[:gate], grader: @grader, with_rubocop: with_rubocop?
        )
        slots = build_slots(ctx[:probes], ctx[:trials_n])
        slots.each_with_index.map { |slot, idx| run_or_skip_slot(slot, idx + 1, slots.size, ctx, executor) }
      end

      def build_slots(probes, trials_n)
        probes.flat_map do |probe|
          OPTIONS.flat_map { |opt| (1..trials_n).map { |num| [probe, opt, num] } }
        end
      end

      def run_or_skip_slot(slot, index, total, ctx, executor)
        probe, opt, num = slot
        existing = ctx[:existing][[probe.rule_id, opt, num]]
        if existing && !(retry_errors? && existing.status == "agent_error")
          @printer.print_trial_skipped(index: index, total: total, result: existing, trials_per_option: ctx[:trials_n])
          return existing
        end

        result = executor.call(probe: probe, rule: ctx[:rules].fetch(probe.rule_id),
                               option: opt, trial: num, store: ctx[:store])
        @printer.print_trial_progress(index: index, total: total, result: result, trials_per_option: ctx[:trials_n])
        result
      end
    end
  end
end
