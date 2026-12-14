# frozen_string_literal: true

module ComprehensionCode
  class OnboardPrompter
    CHOICE_MAP = { "a" => "a", "b" => "b", "n" => "no_preference" }.freeze
    ANSI_COLORS = { "a" => "\e[31m", "b" => "\e[32m" }.freeze
    ANSI_RESET = "\e[0m"
    CODE_INDENT = "    "

    def initialize(input: $stdin, output: $stdout, locale: OnboardLocale.default)
      @input = input
      @output = output
      @locale = locale
    end

    attr_reader :output, :locale

    def prompt(rule:, index:, total:, category_name: nil)
      render_rule(rule: rule, index: index, total: total, category_name: category_name)
      read_valid_choice
    end

    def info(message)
      @output.puts(message)
    end

    private

    def render_rule(rule:, index:, total:, category_name:)
      @output.puts(format_header(rule: rule, index: index, total: total, category_name: category_name))
      @output.puts(format_option(rule_id: rule.rule_id, option: rule.options["a"]))
      @output.puts(format_option(rule_id: rule.rule_id, option: rule.options["b"]))
      @output.print(@locale.ui(:prompt_choice))
    end

    def format_header(rule:, index:, total:, category_name:)
      title = @locale.rule_title(rule)
      if category_name.nil?
        "\n[#{index}/#{total}] #{title} (#{rule.rule_id})"
      else
        "\n[#{index}/#{total}] [#{category_name}] #{title} (#{rule.rule_id})"
      end
    end

    def format_option(rule_id:, option:)
      label = @locale.option_label(rule_id: rule_id, option: option)
      block = "  [#{option.key}] #{label}\n#{indent_code(option.code)}"
      colorize_option(key: option.key, text: block)
    end

    def indent_code(code)
      stripped = code.sub(/\n+\z/, "")
      stripped.split("\n", -1).map { |line| line.empty? ? "" : "#{CODE_INDENT}#{line}" }.join("\n")
    end

    def colorize_option(key:, text:)
      if tty_output?
        "#{ANSI_COLORS.fetch(key)}#{text}#{ANSI_RESET}"
      else
        text
      end
    end

    def tty_output?
      @output.respond_to?(:tty?) && @output.tty?
    end

    def read_valid_choice
      loop do
        line = @input.gets
        return :quit if line.nil?

        mapped = normalize_choice(line)
        if mapped.nil?
          @output.print(@locale.ui(:invalid_choice))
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
