# frozen_string_literal: true

require "spec_helper"
require "tmpdir"
require "yaml"

RSpec.describe ComprehensionCode::Benchmark::TargetsConfig do
  it "loads targets with command and optional env and finds target by name" do
    Dir.mktmpdir do |dir|
      path = File.join(dir, "targets.yml")
      File.write(path, YAML.dump({
                                   "targets" => {
                                     "codex" => { "command" => 'codex exec "{{instruction}}"',
                                                  "env" => { "NO_COLOR" => "1" } },
                                     "claude" => { "command" => 'claude -p "{{instruction}}"' }
                                   }
                                 }))

      config = described_class.load(path)
      target = config.find!("codex")
      expect(target.name).to eq("codex")
      expect(target.command).to eq('codex exec "{{instruction}}"')
      expect(target.env).to eq({ "NO_COLOR" => "1" })
      expect(config.find!("claude").env).to eq({})
    end
  end

  it "raises CommandError when file is missing, malformed, or target is unknown" do
    expect { described_class.load("/nonexistent/targets.yml") }.to raise_error(ComprehensionCode::CommandError)

    Dir.mktmpdir do |dir|
      bad_yaml = File.join(dir, "bad.yml")
      File.write(bad_yaml, "targets: [unclosed")
      expect { described_class.load(bad_yaml) }.to raise_error(ComprehensionCode::CommandError)

      missing_cmd = File.join(dir, "missing_cmd.yml")
      File.write(missing_cmd, YAML.dump({ "targets" => { "broken" => {} } }))
      expect { described_class.load(missing_cmd) }.to raise_error(ComprehensionCode::CommandError)

      valid = File.join(dir, "valid.yml")
      File.write(valid, YAML.dump({ "targets" => { "stub" => { "command" => "true" } } }))
      config = described_class.load(valid)
      expect { config.find!("unknown") }.to raise_error(ComprehensionCode::CommandError, /Unknown target/)
    end
  end
end
