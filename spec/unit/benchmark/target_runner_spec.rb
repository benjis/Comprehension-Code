# frozen_string_literal: true

require "spec_helper"
require "tmpdir"

RSpec.describe ComprehensionCode::Benchmark::TargetRunner do
  subject(:runner) { described_class.new }

  it "interpolates placeholders, sets cwd to sandbox, applies env, and captures stdout/stderr" do
    Dir.mktmpdir do |sandbox_dir|
      script_path = File.join(sandbox_dir, "echo.rb")
      File.write(script_path, <<~'RUBY')
        puts "#{ARGV[0]}|#{Dir.pwd}|#{ENV.fetch('TEST_VAR', nil)}"
        warn "err_line"
      RUBY
      target = ComprehensionCode::Benchmark::Target.new(
        name: "echo_target",
        command: "ruby #{script_path} \"{{instruction}}\"",
        env: { "TEST_VAR" => "hello_env" }
      )

      result = runner.call(target: target, sandbox_dir: sandbox_dir, timeout: 10)

      expect(result.success).to eq(true)
      expect(result.timed_out).to eq(false)
      expect(result.exit_status).to eq(0)
      expect(result.stdout).to include(File.realpath(sandbox_dir))
      expect(result.stdout).to include("hello_env")
      expect(result.stdout).to include("Read TASK.md and POLICY.md")
      expect(result.stderr).to include("err_line")
    end
  end

  it "returns ok: false and timed_out: true when command exceeds timeout" do
    Dir.mktmpdir do |sandbox_dir|
      target = ComprehensionCode::Benchmark::Target.new(
        name: "slow",
        command: "ruby -e 'sleep 5'",
        env: {}
      )

      result = runner.call(target: target, sandbox_dir: sandbox_dir, timeout: 1)

      expect(result.success).to eq(false)
      expect(result.timed_out).to eq(true)
    end
  end

  it "returns ok: false when command exits non-zero" do
    Dir.mktmpdir do |sandbox_dir|
      target = ComprehensionCode::Benchmark::Target.new(
        name: "fail",
        command: "ruby -e 'warn \"boom\"; exit 2'",
        env: {}
      )

      result = runner.call(target: target, sandbox_dir: sandbox_dir, timeout: 10)

      expect(result.success).to eq(false)
      expect(result.timed_out).to eq(false)
      expect(result.exit_status).to eq(2)
      expect(result.stderr).to include("boom")
    end
  end
end
