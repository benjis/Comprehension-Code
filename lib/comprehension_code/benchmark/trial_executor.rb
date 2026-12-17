# frozen_string_literal: true

module ComprehensionCode
  module Benchmark
    class TrialExecutor
      def initialize(target:, timeout:, gate:, grader:, with_rubocop: false)
        @target = target
        @timeout = timeout
        @gate = gate
        @grader = grader
        @with_rubocop = with_rubocop
        @runner = TargetRunner.new
      end

      def call(probe:, rule:, option:, trial:, store:)
        slot = { probe: probe, rule: rule, option: option, trial: trial }
        sandbox = prepare_sandbox(rule.options.fetch(option), probe.prompt)
        exec_res = @runner.call(target: @target, sandbox_dir: sandbox.dir, timeout: @timeout)
        result = evaluate(slot, sandbox, exec_res)
        store.save_trial(result)
        result
      ensure
        sandbox&.cleanup
      end

      private

      def prepare_sandbox(rule_opt, prompt)
        AntiLeakSandbox.prepare(
          policy_text: rule_opt.policy, task_prompt: prompt,
          with_rubocop: @with_rubocop, rubocop_config: rule_opt.rubocop
        )
      end

      def evaluate(slot, sandbox, exec_res)
        err = agent_error_reason(exec_res, sandbox.solution_path)
        return build_result(slot, "agent_error", err, sandbox, exec_res) unless err.nil?

        gate_res = @gate.call(rule_id: slot[:probe].rule_id, solution_path: sandbox.solution_path)
        return build_result(slot, "functional_fail", gate_res.failure_reason, sandbox, exec_res) unless gate_res.passed

        grade_solution(slot, sandbox, exec_res)
      end

      def grade_solution(slot, sandbox, exec_res)
        grade_res = @grader.call(
          solution_path: sandbox.solution_path, rule_id: slot[:probe].rule_id, option: slot[:option],
          probe_option: slot[:probe].option(slot[:option]), rule_option: slot[:rule].options.fetch(slot[:option])
        )
        build_result(slot, grade_res.status, grade_res.failure_reason, sandbox, exec_res)
      end

      def agent_error_reason(exec_res, solution_path)
        return "timeout after #{@timeout}s" if exec_res.timed_out
        return "agent exited with status #{exec_res.exit_status}" unless exec_res.success
        return "missing solution.rb" unless File.file?(solution_path)

        nil
      end

      def build_result(slot, status, reason, sandbox, exec_res)
        TrialResult.new(
          rule_id: slot[:probe].rule_id, option: slot[:option], trial: slot[:trial], status: status,
          duration_s: exec_res.duration_s, failure_reason: reason,
          solution_path: sandbox.solution_path, stdout: exec_res.stdout, stderr: exec_res.stderr
        )
      end
    end
  end
end
