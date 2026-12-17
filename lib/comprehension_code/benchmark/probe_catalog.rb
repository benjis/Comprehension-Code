# frozen_string_literal: true

require "yaml"

module ComprehensionCode
  module Benchmark
    class ProbeOption
      attr_reader :grader, :check

      def initialize(grader:, check:)
        @grader = grader
        @check = check
      end
    end

    class Probe
      attr_reader :rule_id, :category, :prompt, :options

      def initialize(rule_id:, category:, prompt:, options:)
        @rule_id = rule_id
        @category = category
        @prompt = prompt
        @options = options.dup.freeze
      end

      def option(key)
        @options[key.to_s]
      end

      def bidirectional_rubocop?
        opt_a = option("a")
        opt_b = option("b")
        !opt_a.nil? && !opt_b.nil? && opt_a.grader == "rubocop" && opt_b.grader == "rubocop"
      end
    end

    class ProbeCatalog
      class << self
        def load(path)
          raw = load_yaml(path)
          probes = parse_probes(raw, path)
          new(probes: probes, path: path)
        end

        private

        def load_yaml(path)
          unless File.file?(path)
            raise CommandError, "Probes catalog not found: #{path}"
          end

          YAML.safe_load_file(path)
        rescue Psych::SyntaxError => e
          raise CommandError, "Malformed probes YAML (#{path}): #{e.message}"
        end

        def parse_probes(raw, path)
          unless raw.is_a?(Hash) && raw["probes"].is_a?(Array)
            raise CommandError, "Invalid probes catalog (#{path}): missing 'probes' list"
          end

          index = {}
          raw["probes"].each do |entry|
            probe = build_probe(entry, path)
            index[probe.rule_id] = probe
          end
          index
        end

        def build_probe(entry, path)
          unless entry.is_a?(Hash) && entry["rule_id"].is_a?(String) && entry["prompt"].is_a?(String)
            raise CommandError, "Invalid probe entry in #{path}"
          end

          options = parse_options(entry["options"], entry["rule_id"], path)
          Probe.new(
            rule_id: entry["rule_id"],
            category: entry["category"].to_s,
            prompt: entry["prompt"],
            options: options
          )
        end

        def parse_options(raw_options, rule_id, path)
          unless raw_options.is_a?(Hash)
            raise CommandError, "Invalid options for probe '#{rule_id}' in #{path}"
          end

          options = {}
          raw_options.each do |key, opt|
            options[key.to_s] = ProbeOption.new(grader: opt["grader"].to_s, check: opt["check"].to_s)
          end
          options
        end
      end

      attr_reader :path

      def initialize(probes:, path:)
        @probes = probes.dup.freeze
        @path = path
      end

      def find!(rule_id)
        probe = @probes[rule_id.to_s]
        if probe.nil?
          raise CommandError, "Unknown rule '#{rule_id}' in #{@path}"
        end

        probe
      end

      def all
        @probes.values
      end

      def find_by_category!(category_id)
        matches = @probes.values.select { |probe| probe.category == category_id.to_s }
        raise CommandError, "Unknown category '#{category_id}' in #{@path}" if matches.empty?

        matches
      end
    end
  end
end
