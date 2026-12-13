# frozen_string_literal: true

require "open3"
require "tmpdir"
require "yaml"
require "spec_helper"

RSpec.describe "comprehension-code CLI" do
  let(:cli_bin) { File.expand_path("../../bin/comprehension-code", __dir__) }
  let(:catalog_path) { File.expand_path("../../data/rules/ruby_v1.yml", __dir__) }

  def run_cli(*, stdin_data: "")
    Open3.capture3("bundle", "exec", cli_bin, *, stdin_data: stdin_data)
  end

  def mini_option(label:, policy:, code:, cops: {})
    mode = cops.any? ? "builtin" : "policy_only"
    { "label" => label, "policy" => policy, "code" => code, "rubocop" => { "mode" => mode, "cops" => cops } }
  end

  def mini_rule(rule_id:, title:, opt_a:, opt_b:)
    { "rule_id" => rule_id, "category" => "style", "title" => title, "options" => { "a" => opt_a, "b" => opt_b } }
  end

  def mini_rules(conflict:)
    cops_one = { "Layout/LineLength" => { "Max" => 120 } }
    cops_two = conflict ? { "Layout/LineLength" => { "Max" => 80 } } : { "Style/StringLiterals" => {} }
    [
      mini_rule(rule_id: "rule_one", title: "Rule One Title",
                opt_a: mini_option(label: "Option A1", policy: "Follow A1.", code: "foo(a)", cops: cops_one),
                opt_b: mini_option(label: "Option B1", policy: "Follow B1.", code: "foo b")),
      mini_rule(rule_id: "rule_two", title: "Rule Two Title",
                opt_a: mini_option(label: "Option A2", policy: "Follow A2.", code: "\"hello\"", cops: cops_two),
                opt_b: mini_option(label: "Option B2", policy: "Follow B2.", code: "'hello'"))
    ]
  end

  def write_mini_catalog(dir, conflict: false)
    path = File.join(dir, "mini_ruby.yml")
    payload = { "version" => 1, "language" => "ruby",
                "categories" => [{ "id" => "style", "name" => "Style & Clarity" }],
                "rules" => mini_rules(conflict: conflict) }
    File.write(path, YAML.dump(payload))
    path
  end

  describe "CLI entry and failure exit behavior" do
    it "provides an executable bin/comprehension-code and exits non-zero on unknown subcommands" do
      expect(File.executable?(cli_bin)).to be(true)

      stdout, stderr, status = run_cli("unknown_subcommand")

      expect(status.exitstatus).not_to eq(0)
      expect(stdout + stderr).not_to be_empty
    end
  end

  describe "status subcommand" do
    it "displays total, answered, no_preference, pending counts, category progress, and file paths" do
      Dir.mktmpdir do |dir|
        store = ComprehensionCode::ProfileStore.load(language: "ruby", base_dir: dir)
        store.record(rule_id: "mutually_exclusive_branches", choice: "a")
        store.record(rule_id: "unless_keyword", choice: "no_preference")
        store.save

        stdout, stderr, status = run_cli("status", "--policies-dir", dir, "--catalog", catalog_path)

        expect(status.exitstatus).to eq(0), stderr
        expect(stdout).to include("Total: 30")
        expect(stdout).to include("Answered: 1")
        expect(stdout).to include("No Preference: 1")
        expect(stdout).to include("Pending: 28")
        expect(stdout).to include("Branching & Control Flow: 2/5")
        expect(stdout).to include(File.join(dir, "ruby_profile.yml"))
        expect(stdout).to include(File.join(dir, "ruby_implementation_policy.md"))
        expect(stdout).to include(File.join(dir, ".rubocop_personal.yml"))
      end
    end
  end

  describe "export subcommand" do
    it "exports minimal artifacts to --policies-dir by default and supports --with-examples and --out-dir" do
      Dir.mktmpdir do |dir|
        policies_dir = File.join(dir, "policies")
        out_dir = File.join(dir, "custom_out")
        store = ComprehensionCode::ProfileStore.load(language: "ruby", base_dir: policies_dir)
        store.record(rule_id: "mutually_exclusive_branches", choice: "a")
        store.save

        stdout_default, stderr_default, status_default = run_cli(
          "export", "--policies-dir", policies_dir, "--catalog", catalog_path
        )

        expect(status_default.exitstatus).to eq(0), stderr_default
        policy_path = File.join(policies_dir, "ruby_implementation_policy.md")
        rubocop_path = File.join(policies_dir, ".rubocop_personal.yml")
        expect(File.exist?(policy_path)).to be(true)
        expect(File.exist?(rubocop_path)).to be(true)
        expect(File.read(policy_path)).not_to include("**Good:**")
        expect(stdout_default).to include("AGENTS.md")
        expect(stdout_default).to include("inherit_from")
        expect(stdout_default).to include(rubocop_path)

        _stdout_examples, stderr_examples, status_examples = run_cli(
          "export", "--policies-dir", policies_dir, "--out-dir", out_dir, "--with-examples", "--catalog", catalog_path
        )

        expect(status_examples.exitstatus).to eq(0), stderr_examples
        custom_policy_path = File.join(out_dir, "ruby_implementation_policy.md")
        expect(File.exist?(custom_policy_path)).to be(true)
        expect(File.exist?(File.join(out_dir, ".rubocop_personal.yml"))).to be(true)
        expect(File.read(custom_policy_path)).to include("**Good:**")
        expect(File.read(custom_policy_path)).to include("**Bad:**")
      end
    end
  end

  describe "onboard subcommand" do
    it "reports completion with --all and --rule hints when no pending rules remain" do
      Dir.mktmpdir do |dir|
        mini_catalog = write_mini_catalog(dir)
        policies_dir = File.join(dir, "policies")
        store = ComprehensionCode::ProfileStore.load(language: "ruby", base_dir: policies_dir)
        store.record(rule_id: "rule_one", choice: "a")
        store.record(rule_id: "rule_two", choice: "b")
        store.save

        stdout, stderr, status = run_cli("onboard", "--policies-dir", policies_dir, "--catalog", mini_catalog)

        expect(status.exitstatus).to eq(0), stderr
        expect(stdout).to include("--all")
        expect(stdout).to include("--rule")
      end
    end

    it "supports --all, --rule, rejects conflicting flags and unknown rule IDs" do
      Dir.mktmpdir do |dir|
        mini_catalog = write_mini_catalog(dir)
        policies_dir = File.join(dir, "policies")

        _, stderr_conflict, status_conflict = run_cli(
          "onboard", "--all", "--rule", "rule_one", "--policies-dir", policies_dir, "--catalog", mini_catalog
        )
        expect(status_conflict.exitstatus).to eq(1)
        expect(stderr_conflict).to include("Error:")

        _, stderr_unknown, status_unknown = run_cli(
          "onboard", "--rule", "missing_rule", "--policies-dir", policies_dir, "--catalog", mini_catalog
        )
        expect(status_unknown.exitstatus).to eq(1)
        expect(stderr_unknown).to include("Error:")
        expect(stderr_unknown).to include("missing_rule")

        stdout_rule, stderr_rule, status_rule = run_cli(
          "onboard", "--rule", "rule_one", "--policies-dir", policies_dir, "--catalog", mini_catalog,
          stdin_data: "b\n"
        )
        expect(status_rule.exitstatus).to eq(0), stderr_rule
        expect(stdout_rule).to include("Rule One Title")
        reloaded = ComprehensionCode::ProfileStore.load(language: "ruby", base_dir: policies_dir)
        expect(reloaded.choice_for("rule_one")).to eq("b")

        stdout_all, stderr_all, status_all = run_cli(
          "onboard", "--all", "--policies-dir", policies_dir, "--catalog", mini_catalog,
          stdin_data: "a\nn\n"
        )
        expect(status_all.exitstatus).to eq(0), stderr_all
        expect(stdout_all).to include("Rule One Title")
        expect(stdout_all).to include("Rule Two Title")
        reloaded_all = ComprehensionCode::ProfileStore.load(language: "ruby", base_dir: policies_dir)
        expect(reloaded_all.choice_for("rule_one")).to eq("a")
        expect(reloaded_all.choice_for("rule_two")).to eq("no_preference")
      end
    end

    it "displays labels and code snippets, reprompts on invalid input, and handles case-insensitive choices and EOF" do
      Dir.mktmpdir do |dir|
        mini_catalog = write_mini_catalog(dir)
        policies_dir = File.join(dir, "policies")

        stdout, stderr, status = run_cli(
          "onboard", "--policies-dir", policies_dir, "--catalog", mini_catalog,
          stdin_data: "invalid\nA\n"
        )

        expect(status.exitstatus).to eq(0), stderr
        expect(stdout).to include("Rule One Title")
        expect(stdout).to include("Option A1")
        expect(stdout).to include("foo(a)")
        expect(stdout).to include("Option B1")
        expect(stdout).to include("foo b")
        expect(stdout).to match(/invalid/i)

        reloaded = ComprehensionCode::ProfileStore.load(language: "ruby", base_dir: policies_dir)
        expect(reloaded.choice_for("rule_one")).to eq("a")
        expect(reloaded.choice_for("rule_two")).to be_nil
      end
    end

    it "saves atomically per answer, skips export on q quit, and auto-exports on completion" do
      Dir.mktmpdir do |dir|
        mini_catalog = write_mini_catalog(dir)
        policies_dir = File.join(dir, "policies")

        stdout_quit, stderr_quit, status_quit = run_cli(
          "onboard", "--policies-dir", policies_dir, "--catalog", mini_catalog,
          stdin_data: "a\nq\n"
        )

        expect(status_quit.exitstatus).to eq(0), stderr_quit
        expect(stdout_quit).not_to include("inherit_from")
        expect(File.exist?(File.join(policies_dir, ".rubocop_personal.yml"))).to be(false)
        reloaded = ComprehensionCode::ProfileStore.load(language: "ruby", base_dir: policies_dir)
        expect(reloaded.choice_for("rule_one")).to eq("a")
        expect(reloaded.choice_for("rule_two")).to be_nil

        stdout_done, stderr_done, status_done = run_cli(
          "onboard", "--policies-dir", policies_dir, "--catalog", mini_catalog,
          stdin_data: "b\n"
        )

        expect(status_done.exitstatus).to eq(0), stderr_done
        expect(stdout_done).to include("AGENTS.md")
        expect(stdout_done).to include("inherit_from")
        expect(File.exist?(File.join(policies_dir, "ruby_implementation_policy.md"))).to be(true)
        expect(File.exist?(File.join(policies_dir, ".rubocop_personal.yml"))).to be(true)
      end
    end
  end

  describe "domain error handling" do
    it "prints readable errors without stack traces and exits with status 1" do
      Dir.mktmpdir do |dir|
        conflict_catalog = write_mini_catalog(dir, conflict: true)
        policies_dir = File.join(dir, "policies")
        store = ComprehensionCode::ProfileStore.load(language: "ruby", base_dir: policies_dir)
        store.record(rule_id: "rule_one", choice: "a")
        store.record(rule_id: "rule_two", choice: "a")
        store.save

        _, stderr_conflict, status_conflict = run_cli(
          "export", "--policies-dir", policies_dir, "--catalog", conflict_catalog
        )
        expect(status_conflict.exitstatus).to eq(1)
        expect(stderr_conflict).to start_with("Error:")
        expect(stderr_conflict).not_to include(".rb:")

        File.write(File.join(policies_dir, "ruby_profile.yml"), "not: [valid")
        _, stderr_profile, status_profile = run_cli(
          "status", "--policies-dir", policies_dir, "--catalog", conflict_catalog
        )
        expect(status_profile.exitstatus).to eq(1)
        expect(stderr_profile).to start_with("Error:")
        expect(stderr_profile).not_to include(".rb:")
      end
    end
  end
end
