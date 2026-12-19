# frozen_string_literal: true

require "fileutils"
require "tmpdir"
require "yaml"

module ComprehensionCode
  module Benchmark
    class AntiLeakSandbox
      class << self
        def prepare(policy_text:, task_prompt:, with_rubocop: false, rubocop_config: nil)
          dir = Dir.mktmpdir("cc-bench-")
          policy_file = File.join(dir, "POLICY.md")
          task_file = File.join(dir, "TASK.md")

          File.write(policy_file, "#{policy_text.to_s.strip}\n")
          File.write(task_file, build_task_markdown(task_prompt, with_rubocop: with_rubocop))
          write_rubocop_config(dir, rubocop_config) if with_rubocop

          new(dir: dir, policy_file: policy_file, task_file: task_file)
        end

        private

        def write_rubocop_config(dir, rubocop_config)
          config = RubocopGrader.build_isolated_config(rubocop_config)
          File.write(File.join(dir, ".rubocop.yml"), YAML.dump(config))
        end

        def build_task_markdown(task_prompt, with_rubocop:)
          lines = [
            task_prompt.to_s.strip, "", "Requirements:",
            "- Follow the coding style policy in `POLICY.md` in this directory.",
            "- For module-based tasks, make the specified method callable directly on the module.",
            "- Write your complete Ruby implementation to `solution.rb` in this directory."
          ]
          lines << "- You may run `rubocop solution.rb` to check style against `.rubocop.yml`." if with_rubocop
          "#{lines.join("\n")}\n"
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
