# frozen_string_literal: true

require "spec_helper"
require "stringio"

RSpec.describe ComprehensionCode::Benchmark::RunPrinter do
  it "prints benchmark start, trial progress, and summary" do
    output = StringIO.new
    printer = described_class.new(output: output)
    trial = ComprehensionCode::Benchmark::TrialResult.new(
      rule_id: "r1", option: "a", trial: 1, status: "pass", duration_s: 0.5
    )
    summary = ComprehensionCode::Benchmark::RunSummary.build(
      run_id: "run-1", target: "stub", mode: "policy_only", trials: [trial]
    )

    printer.print_start(run_id: "run-1", target_name: "stub")
    printer.print_trial_progress(index: 1, total: 2, result: trial)
    printer.print_summary(summary: summary, run_dir: "/tmp/run-1", report_path: "/tmp/run-1/report.md")

    expect(output.string).to include("run_id=run-1")
    expect(output.string).to include("[1/2] r1 (option a) ... pass (0.5s)")
    expect(output.string).to include("Flipped: 0/1 (0.0%)")
  end
end
