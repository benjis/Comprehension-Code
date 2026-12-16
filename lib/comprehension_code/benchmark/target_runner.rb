# frozen_string_literal: true

require "English"
require "open3"

module ComprehensionCode
  module Benchmark
    class ExecutionResult
      attr_reader :success, :exit_status, :timed_out, :stdout, :stderr, :duration_s

      def initialize(attrs)
        @success = attrs.fetch(:success)
        @exit_status = attrs.fetch(:exit_status)
        @timed_out = attrs.fetch(:timed_out)
        @stdout = attrs.fetch(:stdout)
        @stderr = attrs.fetch(:stderr)
        @duration_s = attrs.fetch(:duration_s)
      end
    end

    class TargetRunner
      SINGLE_LINE_INSTRUCTION =
        "Read TASK.md and POLICY.md in the current directory, then write your Ruby implementation to solution.rb."

      def call(target:, sandbox_dir:, timeout:)
        command = interpolate_command(target.command, sandbox_dir)
        started_at = monotonic_now
        stdout, stderr, status, timed_out = execute_with_timeout(command, target.env, sandbox_dir, timeout)
        build_result(stdout, stderr, status, timed_out, (monotonic_now - started_at).round(3))
      end

      private

      def build_result(stdout, stderr, status, timed_out, duration_s)
        exit_status = status&.exitstatus
        ExecutionResult.new(
          success: !timed_out && exit_status.zero?,
          exit_status: exit_status,
          timed_out: timed_out,
          stdout: stdout,
          stderr: stderr,
          duration_s: duration_s
        )
      end

      def monotonic_now
        Process.clock_gettime(Process::CLOCK_MONOTONIC)
      end

      def interpolate_command(template, sandbox_dir)
        replacements = {
          "{{instruction}}" => SINGLE_LINE_INSTRUCTION,
          "{{workspace}}" => sandbox_dir,
          "{{policy_file}}" => File.join(sandbox_dir, "POLICY.md"),
          "{{task_file}}" => File.join(sandbox_dir, "TASK.md")
        }
        replacements.reduce(template.dup) { |acc, (key, value)| acc.gsub(key, value) }
      end

      def execute_with_timeout(command, env, sandbox_dir, timeout)
        out_r, out_w = IO.pipe
        err_r, err_w = IO.pipe
        pid = spawn_in_sandbox(env, command, sandbox_dir, out_w, err_w)
        readers = [Thread.new { out_r.read }, Thread.new { err_r.read }]
        status, timed_out = wait_process(pid, timeout)
        [readers[0].value, readers[1].value, status, timed_out]
      ensure
        close_pipe(out_r)
        close_pipe(err_r)
      end

      def spawn_in_sandbox(env, command, sandbox_dir, out_w, err_w)
        pid = Process.spawn(env, command, chdir: sandbox_dir, out: out_w, err: err_w, pgroup: true)
        out_w.close
        err_w.close
        pid
      end

      def close_pipe(pipe)
        pipe&.close unless pipe&.closed?
      end

      def wait_process(pid, timeout)
        deadline = monotonic_now + timeout
        loop do
          waited_pid, status = Process.waitpid2(pid, Process::WNOHANG)
          return [status, false] unless waited_pid.nil?
          return handle_timeout(pid) if monotonic_now >= deadline

          sleep 0.05
        end
      end

      def handle_timeout(pid)
        terminate_process_group(pid)
        reap_process(pid)
        [nil, true]
      end

      def reap_process(pid)
        Process.waitpid2(pid)
      rescue Errno::ECHILD
        nil
      end

      def terminate_process_group(pid)
        Process.kill("TERM", -pid)
        sleep 0.1
        return unless Process.waitpid2(pid, Process::WNOHANG).nil?

        Process.kill("KILL", -pid)
      rescue Errno::ESRCH, Errno::EPERM
        nil
      end
    end
  end
end
