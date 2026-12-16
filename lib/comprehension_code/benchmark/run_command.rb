# frozen_string_literal: true

require "securerandom"

module ComprehensionCode
  module Benchmark
    class RunCommand
      DEFAULT_TARGETS_PATH = File.expand_path("../../../benchmark/targets.yml", __dir__)
      DEFAULT_CATALOG_PATH = File.expand_path("../../../data/rules/ruby_v1.yml", __dir__)
      DEFAULT_PROBES_PATH = File.expand_path("../../../data/rules/probes_ruby_v1.yml", __dir__)
      DEFAULT_RUNS_DIR = File.expand_path("../../../benchmark/runs", __dir__)
      OPTIONS = %w[a b].freeze

      def initialize(options = {})
        @target_name = options.fetch(:target_name)
        @rule_id = options.fetch(:rule_id)
        @timeout = options.fetch(:timeout, 120)
        @paths = default_paths.merge(options.slice(:targets_path, :catalog_path, :probes_path, :specs_dir, :runs_dir))
        @printer = RunPrinter.new(output: options.fetch(:output, $stdout))
      end

      def call
        context = validate_inputs!
        run_id = "#{Time.now.strftime('%Y%m%d-%H%M%S')}-#{SecureRandom.hex(3)}"
        store = RunStore.new(run_dir: File.join(@paths[:runs_dir], run_id))
        @printer.print_start(run_id: run_id, target_name: @target_name)
        trials = execute_trials(context: context, store: store)
        summary = RunSummary.build(run_id: run_id, target: @target_name, mode: "policy_only", trials: trials)
        reports = store.write_reports(summary)
        @printer.print_summary(summary: summary, run_dir: store.run_dir, report_path: reports[:report_path])
        summary
      end

      private

      def default_paths
        { targets_path: DEFAULT_TARGETS_PATH, catalog_path: DEFAULT_CATALOG_PATH,
          probes_path: DEFAULT_PROBES_PATH, specs_dir: FunctionalGate::DEFAULT_SPECS_DIR, runs_dir: DEFAULT_RUNS_DIR }
      end

      def validate_inputs!
        validate_basic_flags!
        target = TargetsConfig.load(@paths[:targets_path]).find!(@target_name)
        rule = find_catalog_rule!(RuleCatalog.load(@paths[:catalog_path]))
        probe = load_supported_probe!
        gate = FunctionalGate.new(specs_dir: @paths[:specs_dir])
        gate.spec_path!(@rule_id)
        { target: target, rule: rule, probe: probe, gate: gate }
      end

      def validate_basic_flags!
        raise CommandError, "Missing required --target option" if @target_name.nil? || @target_name.strip.empty?
        raise CommandError, "Missing required --rule option" if @rule_id.nil? || @rule_id.strip.empty?
        raise CommandError, "Invalid --timeout: must be positive" unless @timeout.is_a?(Integer) && @timeout.positive?
      end

      def find_catalog_rule!(catalog)
        rule = catalog.find_rule(@rule_id)
        raise CommandError, "Unknown rule '#{@rule_id}' in #{@paths[:catalog_path]}" if rule.nil?

        rule
      end

      def load_supported_probe!
        probe = ProbeCatalog.load(@paths[:probes_path]).find!(@rule_id)
        raise CommandError, "Rule '#{@rule_id}' requires rubocop grader" unless probe.bidirectional_rubocop?

        probe
      end

      def execute_trials(context:, store:)
        runner = TargetRunner.new
        grader = RubocopGrader.new
        OPTIONS.each_with_index.map do |option, idx|
          result = run_single_trial(context, option, runner, grader, store)
          @printer.print_trial_progress(index: idx + 1, total: OPTIONS.size, result: result)
          result
        end
      end

      def run_single_trial(context, option, runner, grader, store)
        rule_opt = context[:rule].options.fetch(option)
        sandbox = AntiLeakSandbox.prepare(policy_text: rule_opt.policy, task_prompt: context[:probe].prompt)
        exec_res = runner.call(target: context[:target], sandbox_dir: sandbox.dir, timeout: @timeout)
        result = evaluate_trial(option, sandbox, exec_res, context, grader)
        store.save_trial(result)
        result
      ensure
        sandbox&.cleanup
      end

      def evaluate_trial(option, sandbox, exec_res, context, grader)
        agent_err = agent_error_reason(exec_res, sandbox.solution_path)
        return build_trial_result(option, "agent_error", agent_err, sandbox, exec_res) unless agent_err.nil?

        gate_res = context[:gate].call(rule_id: @rule_id, solution_path: sandbox.solution_path)
        unless gate_res.passed
          return build_trial_result(option, "functional_fail", gate_res.failure_reason, sandbox, exec_res)
        end

        grade_with_rubocop(option, sandbox, exec_res, context[:rule], grader)
      end

      def grade_with_rubocop(option, sandbox, exec_res, rule, grader)
        cop_cfg = rule.options.fetch(option).rubocop
        grade_res = grader.call(solution_path: sandbox.solution_path, rubocop_config: cop_cfg)
        build_trial_result(option, grade_res.status, grade_res.failure_reason, sandbox, exec_res)
      end

      def agent_error_reason(exec_res, solution_path)
        return "timeout after #{@timeout}s" if exec_res.timed_out
        return "agent exited with status #{exec_res.exit_status}" unless exec_res.success
        return "missing solution.rb" unless File.file?(solution_path)

        nil
      end

      def build_trial_result(option, status, reason, sandbox, exec_res)
        TrialResult.new(
          rule_id: @rule_id, option: option, trial: 1, status: status, duration_s: exec_res.duration_s,
          failure_reason: reason, solution_path: sandbox.solution_path, stdout: exec_res.stdout, stderr: exec_res.stderr
        )
      end
    end
  end
end
