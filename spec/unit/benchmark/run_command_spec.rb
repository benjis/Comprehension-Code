# frozen_string_literal: true

require "spec_helper"
require "stringio"
require "tmpdir"

RSpec.describe ComprehensionCode::Benchmark::RunCommand do
  it "records agent_error when target exits non-zero or fails to produce solution.rb" do
    Dir.mktmpdir do |tmp|
      targets_path = File.join(tmp, "targets.yml")
      File.write(targets_path, YAML.dump({
                                           "targets" => {
                                             "no_output" => { "command" => "ruby -e 'puts \"done\"'" }
                                           }
                                         }))

      output = StringIO.new
      command = described_class.new(
        target_name: "no_output",
        rule_id: "stabby_lambda_vs_lambda_keyword",
        timeout: 10,
        targets_path: targets_path,
        catalog_path: File.expand_path("../../../data/rules/ruby_v1.yml", __dir__),
        probes_path: File.expand_path("../../../data/rules/probes_ruby_v1.yml", __dir__),
        specs_dir: File.expand_path("../../../benchmark/specs", __dir__),
        runs_dir: File.join(tmp, "runs"),
        output: output
      )

      summary = command.call

      expect(summary.evaluated_rules).to eq(1)
      expect(summary.flipped_rules).to eq(0)
      expect(summary.totals["agent_error"]).to eq(2)
      expect(output.string).to include("agent_error")
    end
  end
end
