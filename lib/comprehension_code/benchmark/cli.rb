# frozen_string_literal: true

module ComprehensionCode
  module Benchmark
    class CLI < Thor
      class << self
        def exit_on_failure?
          true
        end
      end

      desc "run", "Run isolated benchmark trials against an agent target"
      option :target, type: :string, required: true, desc: "Target name in benchmark/targets.yml"
      option :rule, type: :string, desc: "Single rule ID to benchmark"
      option :category, type: :string, desc: "Category ID to filter probes"
      option :trials, type: :numeric, default: 1, desc: "Number of serial trials per option"
      option :timeout, type: :numeric, default: 120, desc: "Per-trial agent timeout in seconds"
      option :with_rubocop, type: :boolean, default: false, desc: "Inject isolated .rubocop.yml into sandbox"
      option :resume, type: :string, desc: "Resume an existing benchmark run by run_id"
      option :retry_errors, type: :boolean, default: false, desc: "Re-run agent_error trials when resuming"
      option :targets_config, type: :string, default: RunCommand::DEFAULT_TARGETS_PATH, desc: "Path to targets.yml"
      option :probes_catalog, type: :string, default: RunCommand::DEFAULT_PROBES_PATH, desc: "Path to probes YAML"
      option :specs_dir, type: :string, default: FunctionalGate::DEFAULT_SPECS_DIR, desc: "Path to functional specs"
      option :runs_dir, type: :string, default: RunCommand::DEFAULT_RUNS_DIR, desc: "Directory for benchmark runs"
      def execute_run
        RunCommand.new(run_command_options).call
      end
      map "run" => :execute_run

      desc "review RUN_ID", "Interactively review pending_human trials for a benchmark run"
      option :runs_dir, type: :string, default: RunCommand::DEFAULT_RUNS_DIR, desc: "Directory for benchmark runs"
      option :probes_catalog, type: :string, default: RunCommand::DEFAULT_PROBES_PATH, desc: "Path to probes YAML"
      def review(run_id)
        ReviewCommand.new(
          run_id: run_id,
          runs_dir: options[:runs_dir],
          probes_path: options[:probes_catalog]
        ).call
      end

      private

      def run_command_options
        path_options.merge(run_mode_options).merge(
          target_name: options[:target], rule_id: options[:rule], category_id: options[:category]
        )
      end

      def run_mode_options
        {
          trials: options[:trials].to_i, timeout: options[:timeout].to_i,
          with_rubocop: options[:with_rubocop], resume_run_id: options[:resume],
          retry_errors: options[:retry_errors]
        }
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
