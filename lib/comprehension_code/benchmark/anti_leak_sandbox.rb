# frozen_string_literal: true

require "fileutils"
require "tmpdir"

module ComprehensionCode
  module Benchmark
    class AntiLeakSandbox
      class << self
        def prepare(policy_text:, task_prompt:)
          dir = Dir.mktmpdir("cc-bench-")
          policy_file = File.join(dir, "POLICY.md")
          task_file = File.join(dir, "TASK.md")

          File.write(policy_file, "#{policy_text.to_s.strip}\n")
          File.write(task_file, build_task_markdown(task_prompt))

          new(dir: dir, policy_file: policy_file, task_file: task_file)
        end

        private

        def build_task_markdown(task_prompt)
          <<~MARKDOWN
            #{task_prompt.to_s.strip}

            Requirements:
            - Follow the coding style policy in `POLICY.md` in this directory.
            - Write your complete Ruby implementation to `solution.rb` in this directory.
          MARKDOWN
        end
      end

      attr_reader :dir, :policy_file, :task_file

      def initialize(dir:, policy_file:, task_file:)
        @dir = dir
        @policy_file = policy_file
        @task_file = task_file
      end

      def solution_path
        File.join(@dir, "solution.rb")
      end

      def cleanup
        FileUtils.rm_rf(@dir)
      end
    end
  end
end
