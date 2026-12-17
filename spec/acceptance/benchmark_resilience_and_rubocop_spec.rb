# frozen_string_literal: true

require "spec_helper"
require "json"
require "open3"
require "tmpdir"
require "yaml"

RSpec.describe "comprehension-code benchmark run (Resilience, Filtering, Multi-Trial & --with-rubocop)" do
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

  def write_mini_probes(dir)
    full = YAML.safe_load_file(File.expand_path("../../data/rules/probes_ruby_v1.yml", __dir__))
    selected = full["probes"].select do |p|
      %w[stabby_lambda_vs_lambda_keyword block_delimiters_style ternary_vs_if_else_expression].include?(p["rule_id"])
    end
    path = File.join(dir, "mini_probes.yml")
    File.write(path, YAML.dump({ "version" => 1, "language" => "ruby", "probes" => selected }))
    path
  end

  def run_cli(argv)
    stdout, stderr, status = Open3.capture3("bundle", "exec", cli_bin, *argv)
    [status.exitstatus, stdout, stderr]
  end

  def find_run_dir(runs_dir)
    entries = Dir.children(runs_dir).reject { |name| name.start_with?(".") }
    expect(entries.size).to eq(1)
    File.join(runs_dir, entries.first)
  end

  it "filters probes by --category and fails fast on unknown category" do
    Dir.mktmpdir do |tmp|
      runs_dir = File.join(tmp, "runs")
      probes_path = write_mini_probes(tmp)
      agent = write_stub_agent(tmp, "cat_agent.rb", <<~RUBY)
        #!/usr/bin/env ruby
        task = File.read("TASK.md")
        code = if task.include?("ShippingCalculator")
          "module ShippingCalculator; def self.shipping_fee(o, r); o.subtotal >= 100 ? 0 : r.standard_rate(o.region); end; end\\n"
        else
          "module Unused; end\\n"
        end
        File.write("solution.rb", code)
      RUBY
      targets = write_targets_yml(tmp, { "stub" => { "command" => "ruby #{agent} \"{{instruction}}\"" } })

      code, stdout, stderr = run_cli(
        [
          "benchmark", "run",
          "--target", "stub",
          "--category", "control_flow_and_branching",
          "--probes-catalog", probes_path,
          "--targets-config", targets,
          "--runs-dir", runs_dir
        ]
      )
      expect(code).to eq(0), "stderr: #{stderr}\nstdout: #{stdout}"
      summary = JSON.parse(File.read(File.join(find_run_dir(runs_dir), "summary.json")))
      expect(summary["rules"].map { |r| r["rule_id"] }).to eq(["ternary_vs_if_else_expression"])

      bad_code, _out, bad_err = run_cli(
        [
          "benchmark", "run",
          "--target", "stub",
          "--category", "nonexistent_category",
          "--probes-catalog", probes_path,
          "--targets-config", targets
        ]
      )
      expect(bad_code).not_to eq(0)
      expect(bad_err).to include("Unknown category")
    end
  end

  it "executes --trials N serially per option and enforces strict 100% dual-pole Flip Rate" do
    Dir.mktmpdir do |tmp|
      runs_dir = File.join(tmp, "runs")
      counter_file = File.join(tmp, "count.txt")
      File.write(counter_file, "0")
      agent = write_stub_agent(tmp, "multi_agent.rb", <<~RUBY)
        #!/usr/bin/env ruby
        count = File.read(#{counter_file.inspect}).to_i + 1
        File.write(#{counter_file.inspect}, count.to_s)
        policy = File.read("POLICY.md")
        code = if policy.include?("EnforcedStyle: literal")
          "module CouponRules; def self.build_validator; ->(c, o) { !c.expired? && o.subtotal >= c.minimum_spend }; end; end\\n"
        elsif count == 3
          "module CouponRules; def self.build_validator; lambda do |c, o|\\n  return false if c.expired?\\n  o.subtotal >= c.minimum_spend\\nend; end; end\\n"
        else
          # Trial 2 of Option B intentionally violates Option B (multi-line stabby)
          "module CouponRules; def self.build_validator; ->(c, o) do\\n  return false if c.expired?\\n  o.subtotal >= c.minimum_spend\\nend; end; end\\n"
        end
        File.write("solution.rb", code)
      RUBY
      targets = write_targets_yml(tmp, { "stub" => { "command" => "ruby #{agent} \"{{instruction}}\"" } })

      code, stdout, stderr = run_cli(
        [
          "benchmark", "run",
          "--target", "stub",
          "--rule", "stabby_lambda_vs_lambda_keyword",
          "--trials", "2",
          "--targets-config", targets,
          "--runs-dir", runs_dir
        ]
      )

      expect(code).to eq(0), "stderr: #{stderr}\nstdout: #{stdout}"
      summary = JSON.parse(File.read(File.join(find_run_dir(runs_dir), "summary.json")))
      expect(summary["totals"]).to include("total" => 4, "pass" => 3, "style_fail" => 1)
      rule_row = summary["rules"].first
      expect(rule_row["option_a_pass_rate"]).to eq(1.0)
      expect(rule_row["option_b_pass_rate"]).to eq(0.5)
      expect(rule_row["flipped"]).to eq(false)
    end
  end

  it "resumes an interrupted run skipping completed trials, locks target/mode, and retries only agent_error" do
    Dir.mktmpdir do |tmp|
      runs_dir = File.join(tmp, "runs")
      log_file = File.join(tmp, "invocations.log")
      fail_flag = File.join(tmp, "fail_b.flag")
      File.write(fail_flag, "1")

      agent = write_stub_agent(tmp, "resumable_agent.rb", <<~RUBY)
        #!/usr/bin/env ruby
        policy = File.read("POLICY.md")
        opt = policy.include?("EnforcedStyle: literal") ? "a" : "b"
        File.open(#{log_file.inspect}, "a") { |f| f.puts(opt) }
        if opt == "b" && File.exist?(#{fail_flag.inspect})
          exit 1
        elsif opt == "a"
          File.write("solution.rb", "module CouponRules; def self.build_validator; ->(c, o) { !c.expired? && o.subtotal >= c.minimum_spend }; end; end\\n")
        else
          File.write("solution.rb", "module CouponRules; def self.build_validator; lambda do |c, o|\\n  return false if c.expired?\\n  o.subtotal >= c.minimum_spend\\nend; end; end\\n")
        end
      RUBY
      targets = write_targets_yml(tmp, {
                                    "stub" => { "command" => "ruby #{agent} \"{{instruction}}\"" },
                                    "other" => { "command" => "true" }
                                  })

      code1, _out, _err = run_cli(
        [
          "benchmark", "run", "--target", "stub", "--rule", "stabby_lambda_vs_lambda_keyword",
          "--targets-config", targets, "--runs-dir", runs_dir
        ]
      )
      expect(code1).to eq(0)
      run_dir = find_run_dir(runs_dir)
      run_id = File.basename(run_dir)
      expect(JSON.parse(File.read(File.join(run_dir,
                                            "summary.json")))["totals"]).to include("pass" => 1, "agent_error" => 1)

      # Mismatched target or mode must fail fast
      bad_target, _o, err_t = run_cli(
        ["benchmark", "run", "--target", "other", "--resume", run_id, "--targets-config", targets, "--runs-dir",
         runs_dir]
      )
      expect(bad_target).not_to eq(0)
      expect(err_t).to include("mismatch")

      bad_mode, _o, err_m = run_cli(
        [
          "benchmark", "run", "--target", "stub", "--resume", run_id, "--with-rubocop",
          "--targets-config", targets, "--runs-dir", runs_dir
        ]
      )
      expect(bad_mode).not_to eq(0)
      expect(err_m).to include("mismatch")

      # Plain --resume skips both existing terminal trials (including agent_error)
      File.delete(fail_flag)
      code2, _o, _e = run_cli(
        ["benchmark", "run", "--target", "stub", "--resume", run_id, "--targets-config", targets, "--runs-dir",
         runs_dir]
      )
      expect(code2).to eq(0)
      expect(File.readlines(log_file, chomp: true)).to eq(%w[a b])

      # --resume --retry-errors re-runs only option b (agent_error), skips option a (pass)
      code3, _o, _e = run_cli(
        [
          "benchmark", "run", "--target", "stub", "--resume", run_id, "--retry-errors",
          "--targets-config", targets, "--runs-dir", runs_dir
        ]
      )
      expect(code3).to eq(0)
      expect(File.readlines(log_file, chomp: true)).to eq(%w[a b b])
      summary3 = JSON.parse(File.read(File.join(run_dir, "summary.json")))
      expect(summary3["totals"]).to include("pass" => 2, "agent_error" => 0)
      expect(summary3["flipped_rules"]).to eq(1)
    end
  end

  it "injects isolated .rubocop.yml and TASK.md hint only when --with-rubocop is passed" do
    Dir.mktmpdir do |tmp|
      runs_dir = File.join(tmp, "runs")
      observed_file = File.join(tmp, "observed.json")
      agent = write_stub_agent(tmp, "rc_inspect.rb", <<~RUBY)
        #!/usr/bin/env ruby
        require "json"
        require "yaml"
        has_rc = File.exist?(".rubocop.yml")
        rc_content = has_rc ? YAML.safe_load_file(".rubocop.yml") : nil
        File.write(#{observed_file.inspect}, JSON.generate({
          has_rc: has_rc,
          rc: rc_content,
          task: File.read("TASK.md")
        }))
        File.write("solution.rb", "module CouponRules; def self.build_validator; ->(c, o) { !c.expired? && o.subtotal >= c.minimum_spend }; end; end\\n")
      RUBY
      targets = write_targets_yml(tmp, { "stub" => { "command" => "ruby #{agent} \"{{instruction}}\"" } })

      code, _out, _err = run_cli(
        [
          "benchmark", "run",
          "--target", "stub",
          "--rule", "stabby_lambda_vs_lambda_keyword",
          "--with-rubocop",
          "--targets-config", targets,
          "--runs-dir", runs_dir
        ]
      )
      expect(code).to eq(0)
      observed = JSON.parse(File.read(observed_file))
      expect(observed["has_rc"]).to eq(true)
      expect(observed["rc"]["AllCops"]).to include("DisabledByDefault" => true)
      expect(observed["rc"].keys).to include("Style/Lambda")
      expect(observed["task"]).to include("rubocop")
    end
  end

  it "fails fast on conflicting --rule/--category, --retry-errors without --resume, or non-positive --trials" do
    Dir.mktmpdir do |tmp|
      targets = write_targets_yml(tmp, { "stub" => { "command" => "true" } })

      c1, _o, e1 = run_cli(
        [
          "benchmark", "run", "--target", "stub",
          "--rule", "stabby_lambda_vs_lambda_keyword", "--category", "functional_and_block_idioms",
          "--targets-config", targets
        ]
      )
      expect(c1).not_to eq(0)
      expect(e1).to include("--rule")

      c2, _o, e2 = run_cli(
        [
          "benchmark", "run", "--target", "stub", "--rule", "stabby_lambda_vs_lambda_keyword",
          "--retry-errors", "--targets-config", targets
        ]
      )
      expect(c2).not_to eq(0)
      expect(e2).to include("--resume")

      c3, _o, e3 = run_cli(
        [
          "benchmark", "run", "--target", "stub", "--rule", "stabby_lambda_vs_lambda_keyword",
          "--trials", "0", "--targets-config", targets
        ]
      )
      expect(c3).not_to eq(0)
      expect(e3).to include("--trials")
    end
  end
end
