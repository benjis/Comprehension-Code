# frozen_string_literal: true

module ComprehensionCode
  module Benchmark
    class CLI < Thor
      class << self
        def exit_on_failure?
          true
        end
      end

      desc "run", "Run isolated benchmark trials for a single rule against an agent target"
      option :target, type: :string, required: true, desc: "Target name in benchmark/targets.yml"
      option :rule, type: :string, required: true, desc: "Rule ID to benchmark"
      option :timeout, type: :numeric, default: 120, desc: "Per-trial agent timeout in seconds"
      option :targets_config, type: :string, default: RunCommand::DEFAULT_TARGETS_PATH, desc: "Path to targets.yml"
      option :probes_catalog, type: :string, default: RunCommand::DEFAULT_PROBES_PATH, desc: "Path to probes YAML"
      option :specs_dir, type: :string, default: FunctionalGate::DEFAULT_SPECS_DIR, desc: "Path to functional specs"
      option :runs_dir, type: :string, default: RunCommand::DEFAULT_RUNS_DIR, desc: "Directory for benchmark runs"
      def execute_run
        RunCommand.new(run_command_options).call
      end
      map "run" => :execute_run

      private

      def run_command_options
        path_options.merge(
          target_name: options[:target], rule_id: options[:rule], timeout: options[:timeout].to_i
        )
      end

      def path_options
        {
          targets_path: options[:targets_config], probes_path: options[:probes_catalog],
          specs_dir: options[:specs_dir], runs_dir: options[:runs_dir],
          catalog_path: parent_options[:catalog] || RunCommand::DEFAULT_CATALOG_PATH
        }
      end
    end
  end
end
