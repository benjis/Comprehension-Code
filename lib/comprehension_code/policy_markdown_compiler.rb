# frozen_string_literal: true

require "fileutils"
require "tempfile"

module ComprehensionCode
  class PolicyCompilationError < StandardError; end

  class PolicyMarkdownCompiler
    class << self
      def compile(catalog:, profile:, base_dir: nil, with_examples: false)
        new(
          catalog: catalog,
          profile: profile,
          base_dir: base_dir,
          with_examples: with_examples
        ).compile
      end
    end

    attr_reader :output_path

    def initialize(catalog:, profile:, base_dir: nil, with_examples: false)
      @catalog = catalog
      @profile = profile
      @renderer = PolicyMarkdownRenderer.new(
        catalog: catalog,
        profile: profile,
        with_examples: with_examples
      )
      validate_language_format!(@catalog.language)
      @output_path = resolve_output_path(language: @catalog.language, base_dir: base_dir)
    end

    def compile
      content = render
      parent_dir = File.dirname(@output_path)
      FileUtils.mkdir_p(parent_dir)
      write_atomically(parent_dir: parent_dir, content: content)
      @output_path
    rescue SystemCallError, IOError => e
      raise PolicyCompilationError, "Failed to compile policy #{@output_path}: #{e.message}"
    end

    def render
      validate_language_match!
      @renderer.render
    end

    private

    def validate_language_format!(language)
      if language.is_a?(String) && ProfileValidator::LANGUAGE_FORMAT.match?(language)
        nil
      else
        raise PolicyCompilationError, "Invalid language: #{language.inspect}"
      end
    end

    def validate_language_match!
      if @catalog.language == @profile.language
        nil
      else
        raise PolicyCompilationError,
              "Catalog language #{@catalog.language.inspect} " \
              "does not match profile language #{@profile.language.inspect}"
      end
    end

    def resolve_output_path(language:, base_dir:)
      dir = base_dir.nil? ? ProfileStore::DEFAULT_BASE_DIR : File.expand_path(base_dir)
      File.join(dir, "#{language}_implementation_policy.md")
    end

    def write_atomically(parent_dir:, content:)
      temp_file = Tempfile.new([".policy_", ".md"], parent_dir)
      temp_path = temp_file.path
      temp_file.write(content)
      temp_file.close
      File.rename(temp_path, @output_path)
    ensure
      clean_up_temp_file(temp_file: temp_file, temp_path: temp_path)
    end

    def clean_up_temp_file(temp_file:, temp_path:)
      temp_file.close if temp_file && !temp_file.closed?
      File.unlink(temp_path) if temp_path && File.exist?(temp_path)
    end
  end
end
