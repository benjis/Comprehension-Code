# frozen_string_literal: true

require "spec_helper"
require "json"
require "open3"
require "tmpdir"
require "yaml"

RSpec.describe "comprehension-code benchmark review (Async Human Verification)" do
  let(:cli_bin) { File.expand_path("../../bin/comprehension-code", __dir__) }

  def write_stub_agent(dir, filename, body)
    path = File.join(dir, filename)
    File.write(path, body)
    File.chmod(0o755, path)
    path
  end

  def write_targets_yml(dir, targets_hash)
    path = File.join(dir, "targets.yml")
    File.write(path, YAML.dump({ "targets" => targets_hash }))
    path
  end

  def run_cli(argv, stdin_data: "")
    stdout, stderr, status = Open3.capture3("bundle", "exec", cli_bin, *argv, stdin_data: stdin_data)
    [status.exitstatus, stdout, stderr]
  end

  def find_run_dir(runs_dir)
    entries = Dir.children(runs_dir).reject { |name| name.start_with?(".") }
    expect(entries.size).to eq(1)
    File.join(runs_dir, entries.first)
  end

  it "records passing human-graded trials as pending_human (excluding from denominators) and resolves via review" do
    Dir.mktmpdir do |tmp|
      runs_dir = File.join(tmp, "runs")
      agent = write_stub_agent(tmp, "human_agent.rb", <<~RUBY)
        #!/usr/bin/env ruby
        File.write("solution.rb", <<~OUT)
          module DiscountCalculator
            def self.apply_discount(items, percent)
              items.sum { |item| item.price * (1 - percent) }
            end
          end
        OUT
      RUBY
      targets = write_targets_yml(tmp, { "stub" => { "command" => "ruby #{agent} \"{{instruction}}\"" } })

      code, stdout, stderr = run_cli(
        [
          "benchmark", "run",
          "--target", "stub",
          "--rule", "fail_fast_contracts_vs_defensive_guards",
          "--targets-config", targets,
          "--runs-dir", runs_dir
        ]
      )
      expect(code).to eq(0), "stderr: #{stderr}\nstdout: #{stdout}"

      run_dir = find_run_dir(runs_dir)
      run_id = File.basename(run_dir)
      summary1 = JSON.parse(File.read(File.join(run_dir, "summary.json")))
      expect(summary1["evaluated_rules"]).to eq(0)
      expect(summary1["pending_human_rules"]).to eq(1)
      expect(summary1["flip_rate"]).to eq(0.0)
      expect(summary1["overall_pass_rate"]).to eq(0.0)
      expect(summary1["totals"]).to include("pending_human" => 2, "pass" => 0)
      expect(File.read(File.join(run_dir, "report.md"))).to include("pending_human")

      # Interactive review: mark option a as pass (p), then quit (q) leaving option b pending
      rev1_code, rev1_out, rev1_err = run_cli(
        ["benchmark", "review", run_id, "--runs-dir", runs_dir],
        stdin_data: "p\nq\n"
      )
      expect(rev1_code).to eq(0), "stderr: #{rev1_err}\nstdout: #{rev1_out}"
      expect(rev1_out).to include("DiscountCalculator")
      expect(rev1_out).to include("No redundant")

      summary2 = JSON.parse(File.read(File.join(run_dir, "summary.json")))
      expect(summary2["totals"]).to include("pass" => 1, "pending_human" => 1)
      expect(summary2["overall_pass_rate"]).to eq(1.0)
      expect(summary2["evaluated_rules"]).to eq(0)
      expect(summary2["pending_human_rules"]).to eq(1)

      trial_a_path = File.join(run_dir, "trials", "fail_fast_contracts_vs_defensive_guards__a__1.json")
      trial_a = JSON.parse(File.read(trial_a_path))
      expect(trial_a["status"]).to eq("pass")
      expect(trial_a["artifacts"]["solution"]).to include("solution.rb")

      # Finish review: mark option b as pass (p) -> rule enters evaluated_rules & flips
      rev2_code, _rev2_out, rev2_err = run_cli(
        ["benchmark", "review", run_id, "--runs-dir", runs_dir],
        stdin_data: "p\n"
      )
      expect(rev2_code).to eq(0), "stderr: #{rev2_err}"

      summary3 = JSON.parse(File.read(File.join(run_dir, "summary.json")))
      expect(summary3["evaluated_rules"]).to eq(1)
      expect(summary3["pending_human_rules"]).to eq(0)
      expect(summary3["flipped_rules"]).to eq(1)
      expect(summary3["flip_rate"]).to eq(1.0)
      expect(summary3["overall_pass_rate"]).to eq(1.0)
    end
  end

  it "records functional_fail (never pending_human) when a human-graded trial fails the Functional Gate" do
    Dir.mktmpdir do |tmp|
      runs_dir = File.join(tmp, "runs")
      agent = write_stub_agent(tmp, "bad_human_agent.rb", <<~RUBY)
        #!/usr/bin/env ruby
        File.write("solution.rb", "module DiscountCalculator; def self.apply_discount(_, _); -999; end; end\\n")
      RUBY
      targets = write_targets_yml(tmp, { "stub" => { "command" => "ruby #{agent} \"{{instruction}}\"" } })

      code, _out, _err = run_cli(
        [
          "benchmark", "run",
          "--target", "stub",
          "--rule", "fail_fast_contracts_vs_defensive_guards",
          "--targets-config", targets,
          "--runs-dir", runs_dir
        ]
      )
      expect(code).to eq(0)
      summary = JSON.parse(File.read(File.join(find_run_dir(runs_dir), "summary.json")))
      expect(summary["totals"]).to include("functional_fail" => 2, "pending_human" => 0)
      expect(summary["evaluated_rules"]).to eq(1)
    end
  end

  it "exits non-zero with clear error when benchmark review is given an unknown run_id" do
    Dir.mktmpdir do |tmp|
      code, _out, err = run_cli(["benchmark", "review", "missing-run-id", "--runs-dir", tmp])
      expect(code).not_to eq(0)
      expect(err).to include("Run manifest not found")
    end
  end
end
