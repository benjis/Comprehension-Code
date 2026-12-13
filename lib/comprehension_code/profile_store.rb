# frozen_string_literal: true

require "fileutils"
require "tempfile"
require "time"
require "yaml"

module ComprehensionCode
  class ProfileError < StandardError; end

  class ProfileStore
    DEFAULT_BASE_DIR = File.expand_path("~/.config/comprehension-workflow/policies")

    class << self
      def load(language:, base_dir: nil)
        ProfileValidator.validate_language!(language)
        file_path = resolve_file_path(language: language, base_dir: base_dir)
        answers = load_answers_if_present(file_path: file_path, language: language)
        new(language: language, file_path: file_path, answers: answers)
      end

      private

      def resolve_file_path(language:, base_dir:)
        dir = base_dir.nil? ? DEFAULT_BASE_DIR : File.expand_path(base_dir)
        File.join(dir, "#{language}_profile.yml")
      end

      def load_answers_if_present(file_path:, language:)
        if File.exist?(file_path)
          data = read_yaml_hash(file_path)
          ProfileValidator.validate_profile_data!(data: data, expected_language: language)
          data["answers"].dup
        else
          {}
        end
      end

      def read_yaml_hash(file_path)
        data = YAML.safe_load_file(file_path, aliases: false)
        if data.is_a?(Hash)
          data
        else
          raise ProfileError, "Profile must be a YAML mapping: #{file_path}"
        end
      rescue Psych::Exception, SystemCallError => e
        raise ProfileError, "Failed to load profile #{file_path}: #{e.message}"
      end
    end

    attr_reader :language, :file_path

    def initialize(language:, file_path:, answers:)
      @language = language.dup.freeze
      @file_path = file_path.dup.freeze
      @answers = answers.dup
    end

    def answers
      @answers.dup.freeze
    end

    def choice_for(rule_id)
      @answers[rule_id]
    end

    def pending_rules(catalog:)
      ProfileValidator.validate_catalog_language!(catalog: catalog, expected_language: @language)
      catalog.rules.reject { |rule| @answers.key?(rule.rule_id) }.freeze
    end

    def record(rule_id:, choice:)
      ProfileValidator.validate_rule_id!(rule_id)
      ProfileValidator.validate_choice!(choice)
      @answers[rule_id] = choice
    end

    def save
      parent_dir = File.dirname(@file_path)
      FileUtils.mkdir_p(parent_dir)
      write_atomically(parent_dir: parent_dir, payload: serialized_payload)
    rescue SystemCallError, IOError => e
      raise ProfileError, "Failed to save profile #{@file_path}: #{e.message}"
    end

    private

    def serialized_payload
      {
        "version" => ProfileValidator::PROFILE_VERSION,
        "language" => @language,
        "updated_at" => Time.now.iso8601,
        "answers" => @answers
      }
    end

    def write_atomically(parent_dir:, payload:)
      temp_file = Tempfile.new([".profile_", ".yml"], parent_dir)
      temp_path = temp_file.path
      temp_file.write(YAML.dump(payload))
      temp_file.close
      File.rename(temp_path, @file_path)
    ensure
      clean_up_temp_file(temp_file: temp_file, temp_path: temp_path)
    end

    def clean_up_temp_file(temp_file:, temp_path:)
      temp_file.close if temp_file && !temp_file.closed?
      File.unlink(temp_path) if temp_path && File.exist?(temp_path)
    end
  end
end
