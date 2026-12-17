# frozen_string_literal: true

require "spec_helper"
require "json"
require "tmpdir"

RSpec.describe ComprehensionCode::Benchmark::RunStore do
  it "atomically saves trial JSON + artifacts and writes summary.json and report.md" do
    Dir.mktmpdir do |dir|
      store = described_class.new(run_dir: dir)
      sandbox_dir = File.join(dir, "sandbox_src")
      FileUtils.mkdir_p(sandbox_dir)
      solution_path = File.join(sandbox_dir, "solution.rb")
      File.write(solution_path, "puts 1\n")

      trial_a = ComprehensionCode::Benchmark::TrialResult.new(
        rule_id: "stabby_lambda_vs_lambda_keyword",
        option: "a",
        trial: 1,
        status: "pass",
        duration_s: 1.1,
        failure_reason: nil,
        solution_path: solution_path,
        stdout: "ok",
        stderr: ""
      )
      trial_b = ComprehensionCode::Benchmark::TrialResult.new(
        rule_id: "stabby_lambda_vs_lambda_keyword",
        option: "b",
        trial: 1,
        status: "style_fail",
        duration_s: 0.9,
        failure_reason: "Style/Lambda: offense",
        solution_path: nil,
        stdout: "",
        stderr: "warn"
      )

      path_a = store.save_trial(trial_a)
      store.save_trial(trial_b)

      expect(File.exist?(path_a)).to eq(true)
      parsed_a = JSON.parse(File.read(path_a))
      expect(parsed_a["status"]).to eq("pass")
      expect(File.read(File.join(dir, parsed_a["artifacts"]["solution"]))).to eq("puts 1\n")

      summary = ComprehensionCode::Benchmark::RunSummary.build(
        run_id: "20261217-105500-abc123",
        target: "stub",
        mode: "policy_only",
        trials: [trial_a, trial_b]
      )
      paths = store.write_reports(summary)

      expect(File.exist?(paths[:summary_path])).to eq(true)
      expect(File.exist?(paths[:report_path])).to eq(true)
      summary_json = JSON.parse(File.read(paths[:summary_path]))
      expect(summary_json["flipped_rules"]).to eq(0)
      expect(File.read(paths[:report_path])).to include("stabby_lambda_vs_lambda_keyword")

      store.save_manifest({ run_id: "r1", target: "stub", with_rubocop: false, trials: 1, rule_ids: ["r"] })
      expect(store.load_manifest!).to include("run_id" => "r1", "target" => "stub")
      loaded = store.load_trials
      expect(loaded[["stabby_lambda_vs_lambda_keyword", "a", 1]].status).to eq("pass")
      expect(loaded[["stabby_lambda_vs_lambda_keyword", "b", 1]].status).to eq("style_fail")
    end
  end
end
