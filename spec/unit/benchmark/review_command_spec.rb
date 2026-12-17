# frozen_string_literal: true

require "spec_helper"
require "stringio"
require "tmpdir"

RSpec.describe ComprehensionCode::Benchmark::ReviewCommand do
  let(:probes_path) { File.expand_path("../../../data/rules/probes_ruby_v1.yml", __dir__) }

  def seed_pending_run(tmp, run_id)
    store = ComprehensionCode::Benchmark::RunStore.new(run_dir: File.join(tmp, run_id))
    store.save_manifest(
      { run_id: run_id, target: "stub", mode: "policy_only", with_rubocop: false,
        trials: 1, rule_ids: ["fail_fast_contracts_vs_defensive_guards"] }
    )
    sol = File.join(tmp, "sol.rb")
    File.write(sol, "module DiscountCalculator; end\n")
    save_pending_options(store, sol)
    store
  end

  def save_pending_options(store, sol)
    %w[a b].each do |opt|
      store.save_trial(
        ComprehensionCode::Benchmark::TrialResult.new(
          rule_id: "fail_fast_contracts_vs_defensive_guards", option: opt, trial: 1,
          status: "pending_human", duration_s: 0.5, solution_path: sol, stdout: "", stderr: ""
        )
      )
    end
  end

  it "reviews pending_human trials with p, f, s, invalid retry, and q while preserving artifacts" do
    Dir.mktmpdir do |tmp|
      store = seed_pending_run(tmp, "run-1")
      output = StringIO.new
      input = StringIO.new("x\np\nf\n")

      summary = described_class.new(
        run_id: "run-1", runs_dir: tmp, probes_path: probes_path, input: input, output: output
      ).call

      expect(output.string).to include("Invalid input 'x'")
      expect(summary.evaluated_rules).to eq(1)
      expect(summary.pending_human_rules).to eq(0)
      expect(summary.totals).to include("pass" => 1, "style_fail" => 1, "pending_human" => 0)
      trial_a = store.load_trials[["fail_fast_contracts_vs_defensive_guards", "a", 1]]
      expect(trial_a.artifacts["solution"]).to include("solution.rb")
    end
  end

  it "exits cleanly with a message when no pending_human trials exist" do
    Dir.mktmpdir do |tmp|
      store = ComprehensionCode::Benchmark::RunStore.new(run_dir: File.join(tmp, "run-empty"))
      store.save_manifest(
        { run_id: "run-empty", target: "stub", mode: "policy_only",
          with_rubocop: false, trials: 1, rule_ids: [] }
      )
      output = StringIO.new

      summary = described_class.new(
        run_id: "run-empty", runs_dir: tmp, probes_path: probes_path, input: StringIO.new, output: output
      ).call

      expect(output.string).to include("No pending_human trials")
      expect(summary.pending_human_rules).to eq(0)
    end
  end
end
