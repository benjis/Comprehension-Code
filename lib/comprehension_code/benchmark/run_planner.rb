# frozen_string_literal: true

require "securerandom"

module ComprehensionCode
  module Benchmark
    class RunPlanner
      def initialize(options:, paths:, grader:)
        @opts = options
        @paths = paths
        @grader = grader
      end

      def plan!
        validate_flags!
        target = TargetsConfig.load(@paths[:targets_path]).find!(target_name)
        state = resolve_run_state(ProbeCatalog.load(@paths[:probes_path]))
        finalize_plan(state, target)
      end

      private

      def finalize_plan(state, target)
        rules = validate_probes_and_specs!(state[:probes], RuleCatalog.load(@paths[:catalog_path]))
        state[:store].save_manifest(build_manifest(state)) unless resuming?
        state.merge(target: target, rules: rules, gate: FunctionalGate.new(specs_dir: @paths[:specs_dir]))
      end

      def target_name = @opts[:target_name]
      def with_rubocop? = @opts.fetch(:with_rubocop, false) == true
      def mode_name = with_rubocop? ? "with_rubocop" : "policy_only"
      def resuming? = !@opts[:resume_run_id].nil? && !@opts[:resume_run_id].to_s.strip.empty?
      def retry_errors? = @opts.fetch(:retry_errors, false) == true

      def validate_flags!
        validate_required_and_combinations!
        validate_positive_int!(:timeout, @opts.fetch(:timeout, 120))
        validate_positive_int!(:trials, @opts.fetch(:trials, 1))
      end

      def validate_required_and_combinations!
        raise CommandError, "Missing required --target option" if target_name.nil? || target_name.strip.empty?
        raise CommandError, "Cannot combine --rule and --category" if @opts[:rule_id] && @opts[:category_id]
        raise CommandError, "--retry-errors requires --resume" if retry_errors? && !resuming?
      end

      def validate_positive_int!(name, value)
        return if value.is_a?(Integer) && value.positive?

        raise CommandError, "Invalid --#{name}: must be positive"
      end

      def resolve_run_state(probe_catalog)
        return load_resumed_state(probe_catalog) if resuming?

        run_id = "#{Time.now.strftime('%Y%m%d-%H%M%S')}-#{SecureRandom.hex(3)}"
        store = RunStore.new(run_dir: File.join(@paths[:runs_dir], run_id))
        { run_id: run_id, store: store, probes: select_probes(probe_catalog),
          trials_n: @opts.fetch(:trials, 1), existing: {} }
      end

      def load_resumed_state(probe_catalog)
        run_id = @opts[:resume_run_id].to_s
        store = RunStore.new(run_dir: File.join(@paths[:runs_dir], run_id))
        manifest = store.load_manifest!
        validate_resume_lock!(run_id, manifest)
        probes = manifest.fetch("rule_ids").map { |id| probe_catalog.find!(id) }
        { run_id: run_id, store: store, probes: probes,
          trials_n: manifest.fetch("trials").to_i, existing: store.load_trials }
      end

      def validate_resume_lock!(run_id, manifest)
        if manifest["target"] != target_name
          raise CommandError, "Resume mismatch for run '#{run_id}': target '#{target_name}' != '#{manifest['target']}'"
        end
        return if manifest["with_rubocop"] == with_rubocop?

        raise CommandError, "Resume mismatch for run '#{run_id}': with_rubocop mode does not match original run"
      end

      def select_probes(probe_catalog)
        return [probe_catalog.find!(@opts[:rule_id])] if @opts[:rule_id]
        return probe_catalog.find_by_category!(@opts[:category_id]) if @opts[:category_id]

        probe_catalog.all
      end

      def validate_probes_and_specs!(probes, catalog)
        gate = FunctionalGate.new(specs_dir: @paths[:specs_dir])
        probes.each_with_object({}) do |probe, rules|
          rule = catalog.find_rule(probe.rule_id)
          raise CommandError, "Unknown rule '#{probe.rule_id}' in #{@paths[:catalog_path]}" if rule.nil?

          @grader.validate_supported!(probe)
          gate.spec_path!(probe.rule_id)
          rules[probe.rule_id] = rule
        end
      end

      def build_manifest(state)
        { run_id: state[:run_id], target: target_name, mode: mode_name, with_rubocop: with_rubocop?,
          trials: state[:trials_n], rule_ids: state[:probes].map(&:rule_id) }
      end
    end
  end
end
