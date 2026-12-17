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
    expect(File.read(sandbox.task_file)).not_to include("rubocop")
  ensure
    sandbox&.cleanup
    expect(Dir.exist?(sandbox.dir)).to eq(false) if sandbox
  end

  it "writes isolated .rubocop.yml and TASK.md hint when with_rubocop is true" do
    cfg = ComprehensionCode::RubocopConfig.new(mode: "builtin",
                                               cops: { "Style/Lambda" => { "EnforcedStyle" => "literal" } })
    sandbox = described_class.prepare(
      policy_text: "Use stabby lambda.",
      task_prompt: "Implement build_validator.",
      with_rubocop: true,
      rubocop_config: cfg
    )

    expect(Dir.children(sandbox.dir).sort).to eq([".rubocop.yml", "POLICY.md", "TASK.md"])
    rc = YAML.safe_load_file(File.join(sandbox.dir, ".rubocop.yml"))
    expect(rc["AllCops"]).to include("DisabledByDefault" => true)
    expect(rc["Style/Lambda"]).to include("Enabled" => true, "EnforcedStyle" => "literal")
    expect(File.read(sandbox.task_file)).to include("rubocop")
  ensure
    sandbox&.cleanup
  end
end
