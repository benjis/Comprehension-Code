# frozen_string_literal: true

require "spec_helper"

RSpec.describe ComprehensionCode::Benchmark::AntiLeakSandbox do
  it "creates an out-of-repo temp directory with only POLICY.md and TASK.md and cleans up" do
    repo_root = File.expand_path("../../..", __dir__)
    sandbox = described_class.prepare(
      policy_text: "Use stabby lambda literal syntax.",
      task_prompt: "Implement build_validator in CouponRules."
    )

    expect(sandbox.dir).not_to start_with(repo_root)
    expect(Dir.children(sandbox.dir).sort).to eq(["POLICY.md", "TASK.md"])
    expect(File.read(sandbox.policy_file)).to eq("Use stabby lambda literal syntax.\n")
    expect(File.read(sandbox.task_file)).to include("Implement build_validator in CouponRules.")
    expect(File.read(sandbox.task_file)).to include("solution.rb")
    expect(File.read(sandbox.task_file)).to include("POLICY.md")
  ensure
    sandbox&.cleanup
    expect(Dir.exist?(sandbox.dir)).to eq(false) if sandbox
  end
end
