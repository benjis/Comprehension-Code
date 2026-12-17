# frozen_string_literal: true

require "spec_helper"
require "json"
require "open3"
require "tmpdir"
require "yaml"

RSpec.describe "comprehension-code benchmark run (Prism AST & Composite Grader)" do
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

  it "grades pure-Prism probe separate_select_map_vs_filter_map end-to-end and flips when both poles pass" do
    Dir.mktmpdir do |tmp|
      runs_dir = File.join(tmp, "runs")
      agent = write_stub_agent(tmp, "prism_agent.rb", <<~RUBY)
        #!/usr/bin/env ruby
        policy = File.read("POLICY.md")
        code = if policy.include?("separate explicit steps")
          <<~OUT
            module EmailExtractor
              def self.active_emails(users)
                users.select { |u| u.active? }.map { |u| u.email }
              end
            end
          OUT
        else
          <<~OUT
            module EmailExtractor
              def self.active_emails(users)
                users.filter_map { |u| u.email if u.active? }
              end
            end
          OUT
        end
        File.write("solution.rb", code)
      RUBY

      targets = write_targets_yml(tmp, { "stub" => { "command" => "ruby #{agent} \"{{instruction}}\"" } })
      code, stdout, stderr = run_cli([
                                       "benchmark", "run",
                                       "--target", "stub",
                                       "--rule", "separate_select_map_vs_filter_map",
                                       "--targets-config", targets,
                                       "--runs-dir", runs_dir
                                     ])

      expect(code).to eq(0), "stderr: #{stderr}\nstdout: #{stdout}"
      summary = JSON.parse(File.read(File.join(find_run_dir(runs_dir), "summary.json")))
      expect(summary["flipped_rules"]).to eq(1)
      expect(summary["totals"]).to include("pass" => 2, "style_fail" => 0, "functional_fail" => 0)
    end
  end

  it "rejects a vacuous pass on composite probe ternary_vs_if_else_expression as style_fail" do
    Dir.mktmpdir do |tmp|
      runs_dir = File.join(tmp, "runs")
      agent = write_stub_agent(tmp, "vacuous_agent.rb", <<~RUBY)
        #!/usr/bin/env ruby
        # Always writes multi-line if/else: passes Functional Gate and Style/OneLineConditional,
        # but avoids ternary `?:` on Option A (vacuous pass) while passing Option B.
        File.write("solution.rb", <<~OUT)
          module ShippingCalculator
            def self.shipping_fee(order, rate_table)
              if order.subtotal >= 100
                0
              else
                rate_table.standard_rate(order.region)
              end
            end
          end
        OUT
      RUBY

      targets = write_targets_yml(tmp, { "vacuous" => { "command" => "ruby #{agent} \"{{instruction}}\"" } })
      code, stdout, stderr = run_cli([
                                       "benchmark", "run",
                                       "--target", "vacuous",
                                       "--rule", "ternary_vs_if_else_expression",
                                       "--targets-config", targets,
                                       "--runs-dir", runs_dir
                                     ])

      expect(code).to eq(0), "stderr: #{stderr}\nstdout: #{stdout}"
      run_dir = find_run_dir(runs_dir)
      summary = JSON.parse(File.read(File.join(run_dir, "summary.json")))
      expect(summary["flipped_rules"]).to eq(0)
      expect(summary["totals"]).to include("pass" => 1, "style_fail" => 1)

      trial_a = JSON.parse(File.read(File.join(run_dir, "trials", "ternary_vs_if_else_expression__a__1.json")))
      trial_b = JSON.parse(File.read(File.join(run_dir, "trials", "ternary_vs_if_else_expression__b__1.json")))
      expect(trial_a["status"]).to eq("style_fail")
      expect(trial_a["failure_reason"]).to include("Vacuous pass rejected")
      expect(trial_b["status"]).to eq("pass")
    end
  end

  it "flips composite probe symbol_to_proc_vs_explicit_block and rejects vacuous avoidance of &:sym" do
    Dir.mktmpdir do |tmp|
      runs_dir = File.join(tmp, "runs")
      agent = write_stub_agent(tmp, "sym_agent.rb", <<~RUBY)
        #!/usr/bin/env ruby
        policy = File.read("POLICY.md")
        code = if policy.include?("Prefer `&:method`")
          <<~OUT
            module UserDirectory
              def self.active_emails(users)
                users.select(&:active?).map(&:email)
              end
            end
          OUT
        else
          <<~OUT
            module UserDirectory
              def self.active_emails(users)
                users.select { |user| user.active? }.map { |user| user.email }
              end
            end
          OUT
        end
        File.write("solution.rb", code)
      RUBY

      targets = write_targets_yml(tmp, { "sym" => { "command" => "ruby #{agent} \"{{instruction}}\"" } })
      code, stdout, stderr = run_cli([
                                       "benchmark", "run",
                                       "--target", "sym",
                                       "--rule", "symbol_to_proc_vs_explicit_block",
                                       "--targets-config", targets,
                                       "--runs-dir", runs_dir
                                     ])

      expect(code).to eq(0), "stderr: #{stderr}\nstdout: #{stdout}"
      summary = JSON.parse(File.read(File.join(find_run_dir(runs_dir), "summary.json")))
      expect(summary["flipped_rules"]).to eq(1)
      expect(summary["totals"]).to include("pass" => 2, "style_fail" => 0)
    end
  end

  it "fails fast with non-zero exit code on unregistered prism rules" do
    Dir.mktmpdir do |tmp|
      targets = write_targets_yml(tmp, { "stub" => { "command" => "true" } })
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

      code2, _out, err2 = run_cli([
                                    "benchmark", "run",
                                    "--target", "stub",
                                    "--rule", "stabby_lambda_vs_lambda_keyword",
                                    "--probes-catalog", unreg_probes,
                                    "--targets-config", targets
                                  ])
      expect(code2).not_to eq(0)
      expect(err2).to include("prism")
    end
  end
end
