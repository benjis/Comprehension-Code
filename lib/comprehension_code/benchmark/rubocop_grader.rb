# frozen_string_literal: true

require "json"
require "open3"
require "tempfile"
require "yaml"

module ComprehensionCode
  module Benchmark
    class GradeResult
      attr_reader :status, :offenses_count, :failure_reason

      def initialize(status:, offenses_count:, failure_reason:)
        @status = status
        @offenses_count = offenses_count
        @failure_reason = failure_reason
      end
    end

    class RubocopGrader
      class << self
        def build_isolated_config(rubocop_config)
          config = { "AllCops" => { "DisabledByDefault" => true, "NewCops" => "disable" } }
          return config if rubocop_config.nil?

          rubocop_config.cops.each do |cop_name, settings|
            cop_hash = { "Enabled" => true }
            settings.each { |key, value| cop_hash[key.to_s] = value } if settings.is_a?(Hash)
            config[cop_name.to_s] = cop_hash
          end
          config
        end
      end

      def call(solution_path:, rubocop_config:)
        Tempfile.create(["rubocop_isolated", ".yml"]) do |tmp|
          tmp.write(YAML.dump(self.class.build_isolated_config(rubocop_config)))
          tmp.flush
          return run_rubocop(solution_path, tmp.path)
        end
      end

      private

      def run_rubocop(solution_path, config_path)
        stdout, stderr, _status = Open3.capture3(
          "bundle", "exec", "rubocop", "--config", config_path, "--format", "json", solution_path
        )
        parse_output(stdout, stderr)
      end

      def parse_output(stdout, stderr)
        parsed = JSON.parse(stdout)
        offenses = parsed.fetch("files", []).flat_map { |file| file.fetch("offenses", []) }
        return GradeResult.new(status: "pass", offenses_count: 0, failure_reason: nil) if offenses.empty?

        reason = offenses.map { |off| "#{off['cop_name']}: #{off['message']}" }.uniq.join("; ")
        GradeResult.new(status: "style_fail", offenses_count: offenses.size, failure_reason: reason)
      rescue JSON::ParserError
        GradeResult.new(status: "style_fail", offenses_count: 1, failure_reason: stderr.strip)
      end
    end
  end
end
