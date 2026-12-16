# frozen_string_literal: true

require "yaml"

module ComprehensionCode
  module Benchmark
    class Target
      attr_reader :name, :command, :env

      def initialize(name:, command:, env: {})
        @name = name
        @command = command
        @env = env.dup.freeze
      end
    end

    class TargetsConfig
      class << self
        def load(path)
          raw = load_yaml(path)
          targets = parse_targets(raw, path)
          new(targets: targets, path: path)
        end

        private

        def load_yaml(path)
          unless File.file?(path)
            raise CommandError, "Targets config not found: #{path}"
          end

          YAML.safe_load_file(path)
        rescue Psych::SyntaxError => e
          raise CommandError, "Malformed targets YAML (#{path}): #{e.message}"
        end

        def parse_targets(raw, path)
          unless raw.is_a?(Hash) && raw["targets"].is_a?(Hash)
            raise CommandError, "Invalid targets config (#{path}): missing 'targets' mapping"
          end

          parsed = {}
          raw["targets"].each do |name, entry|
            parsed[name.to_s] = build_target(name.to_s, entry, path)
          end
          parsed
        end

        def build_target(name, entry, path)
          unless entry.is_a?(Hash) && entry["command"].is_a?(String) && !entry["command"].strip.empty?
            raise CommandError, "Invalid target '#{name}' in #{path}: missing 'command'"
          end

          env = normalize_env(entry["env"], name, path)
          Target.new(name: name, command: entry["command"], env: env)
        end

        def normalize_env(raw_env, name, path)
          return {} if raw_env.nil?

          unless raw_env.is_a?(Hash)
            raise CommandError, "Invalid env for target '#{name}' in #{path}: expected mapping"
          end

          env = {}
          raw_env.each { |key, value| env[key.to_s] = value.to_s }
          env
        end
      end

      attr_reader :path

      def initialize(targets:, path:)
        @targets = targets.dup.freeze
        @path = path
      end

      def find!(name)
        target = @targets[name.to_s]
        if target.nil?
          raise CommandError, "Unknown target '#{name}' in #{@path}"
        end

        target
      end
    end
  end
end
