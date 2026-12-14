# frozen_string_literal: true

require "open3"
require "pty"
require "timeout"
require "tmpdir"
require "yaml"
require "spec_helper"

RSpec.describe "bilingual onboarding and prompter UX" do
  let(:cli_bin) { File.expand_path("../../bin/comprehension-code", __dir__) }
  let(:catalog_path) { File.expand_path("../../data/rules/ruby_v1.yml", __dir__) }

  def run_cli(*, stdin_data: "")
    Open3.capture3("bundle", "exec", cli_bin, *, stdin_data: stdin_data)
  end

  def custom_option(label:, policy:, code:)
    { "label" => label, "policy" => policy, "code" => code, "rubocop" => { "mode" => "policy_only", "cops" => {} } }
  end

  def write_custom_catalog(dir)
    path = File.join(dir, "custom_ruby.yml")
    opt_a = custom_option(label: "Custom Option A", policy: "Follow custom A.", code: "alpha\n\nbeta\n")
    opt_b = custom_option(label: "Custom Option B", policy: "Follow custom B.", code: "gamma")
    rule = { "rule_id" => "custom_rule", "category" => "custom_cat", "title" => "Custom English Title",
             "options" => { "a" => opt_a, "b" => opt_b } }
    payload = { "version" => 1, "language" => "ruby",
                "categories" => [{ "id" => "custom_cat", "name" => "Custom Category" }], "rules" => [rule] }
    File.write(path, YAML.dump(payload))
    path
  end

  describe "pure-English base catalog (ruby_v1.yml)" do
    it "contains only English category names, rule titles, and option labels" do
      catalog = ComprehensionCode::RuleCatalog.load(catalog_path)
      cjk_pattern = /\p{Han}/

      expect(catalog.categories.size).to eq(5)
      expect(catalog.rules.size).to eq(30)

      catalog.categories.each do |category|
        expect(category.name).not_to match(cjk_pattern)
      end

      catalog.rules.each do |rule|
        expect(rule.title).not_to match(cjk_pattern)
        expect(rule.options["a"].label).not_to match(cjk_pattern)
        expect(rule.options["b"].label).not_to match(cjk_pattern)
      end
    end
  end

  describe "default English onboarding (--lang en)" do
    it "renders category header, 4-space indented multi-line code, and plain text without ANSI codes" do
      Dir.mktmpdir do |dir|
        stdout, stderr, status = run_cli(
          "onboard", "--rule", "mutually_exclusive_branches",
          "--policies-dir", dir, "--catalog", catalog_path,
          stdin_data: "a\n"
        )

        expect(status.exitstatus).to eq(0), stderr
        expect(stdout).to include(
          "[1/1] [Branching & Control Flow] Mutually Exclusive Business Outcomes (mutually_exclusive_branches)"
        )
        expect(stdout).to include("  [a] Explicit if/else branches\n    def process(order)\n      if order.valid?")
        expected_b = [
          "  [b] Early Return / Guard Clause",
          "    def process(order)",
          "      return log_invalid(order) unless order.valid?",
          "",
          "      charge(order)",
          "    end"
        ].join("\n")
        expect(stdout).to include(expected_b)
        expect(stdout).to include("Choose [a/b/n(no_preference)/q(quit)]:")
        expect(stdout).not_to match(/\e\[[0-9;]*m/)
      end
    end
  end

  describe "Chinese onboarding (--lang zh)" do
    it "displays Chinese prompts and labels while exporting pure-English artifacts" do
      Dir.mktmpdir do |dir|
        stdout, stderr, status = run_cli(
          "onboard", "--lang", "zh", "--rule", "mutually_exclusive_branches",
          "--policies-dir", dir, "--catalog", catalog_path,
          stdin_data: "a\n"
        )

        expect(status.exitstatus).to eq(0), stderr
        expect(stdout).to include("[1/1] [分支与控制流] 互斥业务结果的表达 (mutually_exclusive_branches)")
        expect(stdout).to include("  [a] 显式 if/else 分支")
        expect(stdout).to include("请选择 [a/b/n(无偏好)/q(退出)]:")

        policy_content = File.read(File.join(dir, "ruby_implementation_policy.md"))
        rubocop_content = File.read(File.join(dir, ".rubocop_personal.yml"))
        expect(policy_content).to include("For mutually exclusive business outcomes")
        expect(policy_content).not_to match(/\p{Han}/)
        expect(rubocop_content).to include("Style/GuardClause")
        expect(rubocop_content).not_to match(/\p{Han}/)

        profile = ComprehensionCode::ProfileStore.load(language: "ruby", base_dir: dir)
        expect(profile.choice_for("mutually_exclusive_branches")).to eq("a")
      end
    end

    it "falls back to base catalog strings for unknown IDs while localizing UI prompts" do
      Dir.mktmpdir do |dir|
        custom_catalog = write_custom_catalog(dir)
        policies_dir = File.join(dir, "policies")

        stdout, stderr, status = run_cli(
          "onboard", "--lang", "zh", "--policies-dir", policies_dir, "--catalog", custom_catalog,
          stdin_data: "a\n"
        )

        expect(status.exitstatus).to eq(0), stderr
        expect(stdout).to include("[1/1] [Custom Category] Custom English Title (custom_rule)")
        expect(stdout).to include("  [a] Custom Option A")
        expect(stdout).to include("请选择 [a/b/n(无偏好)/q(退出)]:")
      end
    end
  end

  describe "TTY color highlighting" do
    it "wraps Option A in ANSI red and Option B in ANSI green when stdout is a TTY" do
      Dir.mktmpdir do |dir|
        master, slave = PTY.open
        pid = Process.spawn(
          "bundle", "exec", cli_bin,
          "onboard", "--rule", "mutually_exclusive_branches",
          "--policies-dir", dir, "--catalog", catalog_path,
          in: slave, out: slave, err: slave
        )
        slave.close
        master.write("a\n")
        output = +""
        Timeout.timeout(10) do
          loop do
            chunk = master.readpartial(4096)
            output << chunk
          rescue EOFError, Errno::EIO
            break
          end
        end
        _, status = Process.wait2(pid)
        master.close

        expect(status.exitstatus).to eq(0)
        expect(output).to include("\e[31m  [a] Explicit if/else branches")
        expect(output).to include("\e[32m  [b] Early Return / Guard Clause")
        expect(output).to include("\e[0m")
      end
    end
  end

  describe "invalid --lang handling" do
    it "fails fast with exit code 1 and a readable error on stderr" do
      Dir.mktmpdir do |dir|
        _, stderr, status = run_cli(
          "onboard", "--lang", "fr", "--policies-dir", dir, "--catalog", catalog_path
        )

        expect(status.exitstatus).to eq(1)
        expect(stderr).to start_with("Error:")
        expect(stderr).to include("fr")
        expect(stderr).not_to include(".rb:")
      end
    end
  end
end
