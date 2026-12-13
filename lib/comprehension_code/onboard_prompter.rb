# frozen_string_literal: true

module ComprehensionCode
  class OnboardPrompter
    CHOICE_MAP = { "a" => "a", "b" => "b", "n" => "no_preference" }.freeze

    def initialize(input: $stdin, output: $stdout)
      @input = input
      @output = output
    end

    def prompt(rule:, index:, total:)
      render_rule(rule: rule, index: index, total: total)
      read_valid_choice
    end

    def info(message)
      @output.puts(message)
    end

    attr_reader :output

    private

    def render_rule(rule:, index:, total:)
      opt_a = rule.options["a"]
      opt_b = rule.options["b"]
      @output.puts("\n[#{index}/#{total}] #{rule.title} (#{rule.rule_id})")
      @output.puts("  [a] #{opt_a.label}\n      #{opt_a.code}")
      @output.puts("  [b] #{opt_b.label}\n      #{opt_b.code}")
      @output.print("Choose [a/b/n(no_preference)/q(quit)]: ")
    end

    def read_valid_choice
      loop do
        line = @input.gets
        return :quit if line.nil?

        mapped = normalize_choice(line)
        if mapped.nil?
          @output.print("Invalid choice. Enter a, b, n, or q: ")
        else
          return mapped
        end
      end
    end

    def normalize_choice(raw)
      token = raw.strip.downcase
      if token == "q"
        :quit
      else
        CHOICE_MAP[token]
      end
    end
  end
end
