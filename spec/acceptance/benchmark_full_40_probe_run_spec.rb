# frozen_string_literal: true

require "spec_helper"
require "json"
require "open3"
require "tmpdir"
require "yaml"

RSpec.describe "Full 40-Probe End-to-End Benchmark Run + Review" do
  let(:cli_bin) { File.expand_path("../../bin/comprehension-code", __dir__) }
  let(:fixtures_path) { File.expand_path("../fixtures/probe_solutions_ruby_v1.yml", __dir__) }
  let(:catalog_path) { File.expand_path("../../data/rules/ruby_v1.yml", __dir__) }

  def run_cli(argv, stdin_data: "")
    stdout, stderr, status = Open3.capture3("bundle", "exec", cli_bin, *argv, stdin_data: stdin_data)
    [status.exitstatus, stdout, stderr]
  end

  it "runs all 40 probes (80 trials) against a stub agent and resolves all 4 pending_human trials via review" do
    Dir.mktmpdir do |tmp|
      runs_dir = File.join(tmp, "runs")
      agent_path = File.join(tmp, "stub_all_40.rb")
      File.write(agent_path, <<~RUBY)
        #!/usr/bin/env ruby
        require "yaml"
        catalog = YAML.safe_load_file(#{catalog_path.inspect})
        fixtures = YAML.safe_load_file(#{fixtures_path.inspect})
        policy = File.read("POLICY.md").strip
        matched = nil
        catalog["rules"].each do |rule|
          %w[a b].each do |opt|
            if rule.dig("options", opt, "policy").to_s.strip == policy
              matched = fixtures.fetch(rule["rule_id"]).fetch(opt)
              break
            end
          end
          break if matched
        end
        abort "No fixture matched POLICY.md" unless matched
        File.write("solution.rb", matched)
      RUBY
      File.chmod(0o755, agent_path)

      targets_path = File.join(tmp, "targets.yml")
      File.write(targets_path, YAML.dump({ "targets" => { "stub_all" => { "command" => "ruby #{agent_path}" } } }))

      code, stdout, stderr = run_cli(
        ["benchmark", "run", "--target", "stub_all", "--targets-config", targets_path, "--runs-dir", runs_dir]
      )
      expect(code).to eq(0), "stderr: #{stderr}\nstdout: #{stdout}"

      run_id = Dir.children(runs_dir).reject { |n| n.start_with?(".") }.first
      run_dir = File.join(runs_dir, run_id)
      summary1 = JSON.parse(File.read(File.join(run_dir, "summary.json")))
      expect(summary1["evaluated_rules"]).to eq(38)
      expect(summary1["pending_human_rules"]).to eq(2)
      expect(summary1["flipped_rules"]).to eq(38)
      expect(summary1["totals"]).to include("total" => 80, "pass" => 76, "pending_human" => 4)

      rev_code, rev_out, rev_err = run_cli(
        ["benchmark", "review", run_id, "--runs-dir", runs_dir],
        stdin_data: "p\np\np\np\n"
      )
      expect(rev_code).to eq(0), "stderr: #{rev_err}\nstdout: #{rev_out}"

      summary2 = JSON.parse(File.read(File.join(run_dir, "summary.json")))
      expect(summary2["evaluated_rules"]).to eq(40)
      expect(summary2["pending_human_rules"]).to eq(0)
      expect(summary2["flipped_rules"]).to eq(40)
      expect(summary2["flip_rate"]).to eq(1.0)
      expect(summary2["overall_pass_rate"]).to eq(1.0)
      expect(summary2["rules"].size).to eq(40)
      expect(File.read(File.join(run_dir, "report.md"))).to include("40/40 (100.0%)")
    end
  end
end
