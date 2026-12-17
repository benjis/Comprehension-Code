# frozen_string_literal: true

require "spec_helper"
require "tmpdir"
require "yaml"

RSpec.describe ComprehensionCode::Benchmark::RunPlanner do
  let(:catalog_path) { File.expand_path("../../../data/rules/ruby_v1.yml", __dir__) }
  let(:probes_path) { File.expand_path("../../../data/rules/probes_ruby_v1.yml", __dir__) }
  let(:specs_dir) { File.expand_path("../../../benchmark/specs", __dir__) }

  def build_planner(tmp, opts)
    targets_path = File.join(tmp, "targets.yml")
    File.write(targets_path, YAML.dump({ "targets" => { "stub" => { "command" => "true" } } }))
    paths = {
      targets_path: targets_path, catalog_path: catalog_path, probes_path: probes_path,
      specs_dir: specs_dir, runs_dir: File.join(tmp, "runs")
    }
    described_class.new(options: opts, paths: paths, grader: ComprehensionCode::Benchmark::ComplianceGrader.new)
  end

  it "plans a new run, writes run.json, and rejects conflicting flags" do
    Dir.mktmpdir do |tmp|
      ctx = build_planner(tmp, { target_name: "stub", rule_id: "stabby_lambda_vs_lambda_keyword", trials: 2 }).plan!
      expect(ctx[:trials_n]).to eq(2)
      expect(ctx[:store].load_manifest!).to include("target" => "stub", "trials" => 2)

      bad1 = build_planner(tmp, { target_name: "stub", rule_id: "a", category_id: "b" })
      expect { bad1.plan! }.to raise_error(ComprehensionCode::CommandError, /--rule/)

      bad2 = build_planner(tmp, { target_name: "stub", rule_id: "a", retry_errors: true })
      expect { bad2.plan! }.to raise_error(ComprehensionCode::CommandError, /--resume/)
    end
  end
end
