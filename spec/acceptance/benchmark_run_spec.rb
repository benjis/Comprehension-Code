# frozen_string_literal: true

require "spec_helper"
require "json"
require "open3"
require "tmpdir"
require "yaml"

RSpec.describe "comprehension-code benchmark run (Single-Probe Tracer Bullet)" do
  let(:repo_root) { File.expand_path("../..", __dir__) }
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

  def run_cli(argv)
    stdout, stderr, status = Open3.capture3("bundle", "exec", cli_bin, *argv)
    [status.exitstatus, stdout, stderr]
  end

  def find_run_dir(runs_dir)
    entries = Dir.children(runs_dir).reject { |name| name.start_with?(".") }
    expect(entries.size).to eq(1)
    File.join(runs_dir, entries.first)
  end

  it "runs Option A and B serially, flips when both pass, and writes trial artifacts, summary.json, and report.md" do
    Dir.mktmpdir do |tmp|
      runs_dir = File.join(tmp, "runs")
      agent_script = write_stub_agent(tmp, "agent.rb", <<~'RUBY')
        #!/usr/bin/env ruby
        policy = File.read("POLICY.md")
        code = if policy.include?("EnforcedStyle: literal")
          <<~OUT
            module CouponRules
              def self.build_validator
                ->(coupon, order) { coupon.expired? ? false : order.subtotal >= coupon.minimum_spend }
              end
            end
          OUT
        else
          <<~OUT
            module CouponRules
              def self.build_validator
                lambda do |coupon, order|
                  return false if coupon.expired?

                  order.subtotal >= coupon.minimum_spend
                end
              end
            end
          OUT
        end
        File.write("solution.rb", code)
        puts "generated for #{ENV.fetch('CUSTOM_MARKER', 'none')}"
        warn "agent stderr note"
      RUBY

      targets_path = write_targets_yml(tmp, {
                                         "stub_agent" => {
                                           "command" => "ruby #{agent_script} " \
                                                        "\"{{instruction}}\" \"{{workspace}}\" " \
                                                        "\"{{policy_file}}\" \"{{task_file}}\"",
                                           "env" => { "CUSTOM_MARKER" => "tracer_ok" }
                                         }
                                       })

      code, stdout, stderr = run_cli([
                                       "benchmark", "run",
                                       "--target", "stub_agent",
                                       "--rule", "stabby_lambda_vs_lambda_keyword",
                                       "--targets-config", targets_path,
                                       "--runs-dir", runs_dir
                                     ])

      expect(code).to eq(0), "stderr: #{stderr}\nstdout: #{stdout}"
      expect(stdout).to include("Flipped: 1/1 (100.0%)")

      run_dir = find_run_dir(runs_dir)
      expect(File.basename(run_dir)).to match(/\A\d{8}-\d{6}-[0-9a-f]{6}\z/)

      summary = JSON.parse(File.read(File.join(run_dir, "summary.json")))
      expect(summary["target"]).to eq("stub_agent")
      expect(summary["mode"]).to eq("policy_only")
      expect(summary["evaluated_rules"]).to eq(1)
      expect(summary["flipped_rules"]).to eq(1)
      expect(summary["flip_rate"]).to eq(1.0)
      expect(summary["totals"]).to include("total" => 2, "pass" => 2, "style_fail" => 0, "functional_fail" => 0,
                                           "agent_error" => 0)

      rule_entry = summary["rules"].first
      expect(rule_entry["rule_id"]).to eq("stabby_lambda_vs_lambda_keyword")
      expect(rule_entry["option_a_pass_rate"]).to eq(1.0)
      expect(rule_entry["option_b_pass_rate"]).to eq(1.0)
      expect(rule_entry["flipped"]).to eq(true)

      report = File.read(File.join(run_dir, "report.md"))
      expect(report).to include("stabby_lambda_vs_lambda_keyword")
      expect(report).to include("100.0%")

      trial_a = JSON.parse(File.read(File.join(run_dir, "trials", "stabby_lambda_vs_lambda_keyword__a__1.json")))
      expect(trial_a["status"]).to eq("pass")
      expect(File.read(File.join(run_dir, trial_a["artifacts"]["stdout"]))).to include("generated for tracer_ok")
      expect(File.read(File.join(run_dir, trial_a["artifacts"]["stderr"]))).to include("agent stderr note")
      expect(File.exist?(File.join(run_dir, trial_a["artifacts"]["solution"]))).to eq(true)
    end
  end

  it("isolates the agent in an out-of-repo sandbox containing only POLICY.md and TASK.md " \
     "and passes single-line instruction") do
    Dir.mktmpdir do |tmp|
      runs_dir = File.join(tmp, "runs")
      observed_file = File.join(tmp, "observed.json")

      agent_script = write_stub_agent(tmp, "inspect_agent.rb", <<~RUBY)
        #!/usr/bin/env ruby
        require "json"
        File.write(#{observed_file.inspect}, JSON.generate({
          cwd: Dir.pwd,
          entries: Dir.children(".").sort,
          instruction: ARGV[0],
          policy: File.read("POLICY.md"),
          task: File.read("TASK.md")
        }))
        File.write("solution.rb", "module CouponRules; def self.build_validator; ->(c, o) { !c.expired? && o.subtotal >= c.minimum_spend }; end; end\n")
      RUBY

      targets_path = write_targets_yml(tmp, {
                                         "inspector" => { "command" => "ruby #{agent_script} \"{{instruction}}\"" }
                                       })

      code, _stdout, _stderr = run_cli([
                                         "benchmark", "run",
                                         "--target", "inspector",
                                         "--rule", "stabby_lambda_vs_lambda_keyword",
                                         "--targets-config", targets_path,
                                         "--runs-dir", runs_dir
                                       ])

      expect(code).to eq(0)
      observed = JSON.parse(File.read(observed_file))
      expect(observed["cwd"]).not_to start_with(repo_root)
      expect(Dir.exist?(observed["cwd"])).to eq(false)
      expect(observed["entries"]).to eq(["POLICY.md", "TASK.md"])
      expect(observed["instruction"]).not_to include("\n")
      expect(observed["policy"]).not_to include("Option A")
      expect(observed["policy"]).not_to include("Option B")
      expect(observed["task"]).to include("solution.rb")
      expect(observed["task"]).to include("CouponRules")
    end
  end

  it("short-circuits functional failures to functional_fail and grades style failures " \
     "with isolated RuboCop as style_fail") do
    Dir.mktmpdir do |tmp|
      runs_dir = File.join(tmp, "runs")
      agent_script = write_stub_agent(tmp, "mixed_agent.rb", <<~RUBY)
        #!/usr/bin/env ruby
        policy = File.read("POLICY.md")
        if policy.include?("EnforcedStyle: literal")
          # Functional failure (always returns true), even though lambda syntax is stabby literal
          File.write("solution.rb", <<~OUT)
            module CouponRules
              def self.build_validator
                ->(_coupon, _order) { true }
              end
            end
          OUT
        else
          # Functional pass, but violates Option B (multi-line stabby instead of lambda do..end)
          File.write("solution.rb", <<~OUT)
            module CouponRules
              def self.build_validator
                ->(coupon, order) do
                  return false if coupon.expired?

                  order.subtotal >= coupon.minimum_spend
                end
              end
            end
          OUT
        end
      RUBY

      targets_path = write_targets_yml(tmp, {
                                         "mixed" => { "command" => "ruby #{agent_script} \"{{instruction}}\"" }
                                       })

      code, _stdout, _stderr = run_cli([
                                         "benchmark", "run",
                                         "--target", "mixed",
                                         "--rule", "stabby_lambda_vs_lambda_keyword",
                                         "--targets-config", targets_path,
                                         "--runs-dir", runs_dir
                                       ])

      expect(code).to eq(0)
      run_dir = find_run_dir(runs_dir)
      summary = JSON.parse(File.read(File.join(run_dir, "summary.json")))
      expect(summary["totals"]).to include("functional_fail" => 1, "style_fail" => 1, "pass" => 0)
      expect(summary["flipped_rules"]).to eq(0)

      trial_a = JSON.parse(File.read(File.join(run_dir, "trials", "stabby_lambda_vs_lambda_keyword__a__1.json")))
      trial_b = JSON.parse(File.read(File.join(run_dir, "trials", "stabby_lambda_vs_lambda_keyword__b__1.json")))
      expect(trial_a["status"]).to eq("functional_fail")
      expect(trial_b["status"]).to eq("style_fail")
    end
  end

  it "records agent_error on timeout, non-zero exit, or missing solution.rb without aborting remaining trials" do
    Dir.mktmpdir do |tmp|
      runs_dir = File.join(tmp, "runs")
      agent_script = write_stub_agent(tmp, "flaky_agent.rb", <<~RUBY)
        #!/usr/bin/env ruby
        policy = File.read("POLICY.md")
        if policy.include?("EnforcedStyle: literal")
          sleep 5
        else
          File.write("solution.rb", <<~OUT)
            module CouponRules
              def self.build_validator
                lambda do |coupon, order|
                  return false if coupon.expired?

                  order.subtotal >= coupon.minimum_spend
                end
              end
            end
          OUT
        end
      RUBY

      targets_path = write_targets_yml(tmp, {
                                         "flaky" => { "command" => "ruby #{agent_script} \"{{instruction}}\"" }
                                       })

      code, _stdout, _stderr = run_cli([
                                         "benchmark", "run",
                                         "--target", "flaky",
                                         "--rule", "stabby_lambda_vs_lambda_keyword",
                                         "--timeout", "1",
                                         "--targets-config", targets_path,
                                         "--runs-dir", runs_dir
                                       ])

      expect(code).to eq(0)
      run_dir = find_run_dir(runs_dir)
      summary = JSON.parse(File.read(File.join(run_dir, "summary.json")))
      expect(summary["totals"]).to include("agent_error" => 1, "pass" => 1)
    end
  end

  it "fails fast with non-zero exit code on unknown target, unknown rule, non-positive timeout, or non-rubocop rule" do
    Dir.mktmpdir do |tmp|
      targets_path = write_targets_yml(tmp, {
                                         "stub" => { "command" => "true" }
                                       })

      code1, _out, err1 = run_cli([
                                    "benchmark", "run", "--target", "missing",
                                    "--rule", "stabby_lambda_vs_lambda_keyword",
                                    "--targets-config", targets_path
                                  ])
      expect(code1).not_to eq(0)
      expect(err1).to include("Unknown target")

      code2, _out, err2 = run_cli([
                                    "benchmark", "run", "--target", "stub", "--rule", "nonexistent_rule",
                                    "--targets-config", targets_path
                                  ])
      expect(code2).not_to eq(0)
      expect(err2).to include("Unknown rule")

      code3, _out, err3 = run_cli([
                                    "benchmark", "run", "--target", "stub", "--rule", "stabby_lambda_vs_lambda_keyword",
                                    "--timeout", "0", "--targets-config", targets_path
                                  ])
      expect(code3).not_to eq(0)
      expect(err3).to include("timeout")

      unreg_probes = File.join(tmp, "unreg_probes.yml")
      File.write(unreg_probes, YAML.dump(
                                 {
                                   "version" => 1, "language" => "ruby",
                                   "probes" => [
                                     {
                                       "rule_id" => "stabby_lambda_vs_lambda_keyword",
                                       "category" => "functional_and_block_idioms",
                                       "prompt" => "p",
                                       "options" => {
                                         "a" => { "grader" => "rubocop", "check" => "" },
                                         "b" => { "grader" => "prism", "check" => "" }
                                       }
                                     }
                                   ]
                                 }
                               ))

      code4, _out, err4 = run_cli([
                                    "benchmark", "run", "--target", "stub",
                                    "--rule", "stabby_lambda_vs_lambda_keyword",
                                    "--probes-catalog", unreg_probes,
                                    "--targets-config", targets_path
                                  ])
      expect(code4).not_to eq(0)
      expect(err4).to include("Unsupported grader")
    end
  end
end
