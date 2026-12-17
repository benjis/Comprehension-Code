# frozen_string_literal: true

require "spec_helper"
require "tmpdir"
require "yaml"

RSpec.describe ComprehensionCode::Benchmark::ProbeCatalog do
  it "loads probes_ruby_v1.yml and finds probe by rule_id" do
    path = File.expand_path("../../../data/rules/probes_ruby_v1.yml", __dir__)
    catalog = described_class.load(path)
    probe = catalog.find!("stabby_lambda_vs_lambda_keyword")

    expect(probe.rule_id).to eq("stabby_lambda_vs_lambda_keyword")
    expect(probe.prompt).to include("CouponRules")
    expect(probe.option("a").grader).to eq("rubocop")
    expect(probe.option("b").grader).to eq("rubocop")
    expect(catalog.all.size).to eq(40)
    expect(catalog.find_by_category!("control_flow_and_branching")).not_to be_empty
    expect do
      catalog.find_by_category!("unknown_cat")
    end.to raise_error(ComprehensionCode::CommandError, /Unknown category/)
  end

  it "raises CommandError when file is missing, malformed, or rule_id is unknown" do
    expect { described_class.load("/nonexistent/probes.yml") }.to raise_error(ComprehensionCode::CommandError)

    Dir.mktmpdir do |dir|
      bad = File.join(dir, "bad.yml")
      File.write(bad, "probes: [")
      expect { described_class.load(bad) }.to raise_error(ComprehensionCode::CommandError)
    end

    path = File.expand_path("../../../data/rules/probes_ruby_v1.yml", __dir__)
    catalog = described_class.load(path)
    expect { catalog.find!("missing_rule_id") }.to raise_error(ComprehensionCode::CommandError, /Unknown rule/)
  end
end
