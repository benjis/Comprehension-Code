# frozen_string_literal: true

require "spec_helper"
require "tmpdir"

RSpec.describe ComprehensionCode::Benchmark::PrismGrader do
  subject(:grader) { described_class.new }

  it "parses solution.rb with stdlib Prism and returns pass or style_fail" do
    Dir.mktmpdir do |dir|
      path = File.join(dir, "solution.rb")
      File.write(path, "users.filter_map { |u| u.email if u.active? }\n")

      pass_res = grader.call(solution_path: path, rule_id: "separate_select_map_vs_filter_map", option: "b")
      expect(pass_res.status).to eq("pass")
      expect(pass_res.offenses_count).to eq(0)

      fail_res = grader.call(solution_path: path, rule_id: "separate_select_map_vs_filter_map", option: "a")
      expect(fail_res.status).to eq("style_fail")
      expect(fail_res.failure_reason).not_to be_empty
    end
  end

  it "returns style_fail with clear reason on parse error or unreadable file" do
    Dir.mktmpdir do |dir|
      bad_path = File.join(dir, "broken.rb")
      File.write(bad_path, "def broken(\n")

      res = grader.call(solution_path: bad_path, rule_id: "separate_select_map_vs_filter_map", option: "a")
      expect(res.status).to eq("style_fail")
      expect(res.failure_reason).to include("Prism parse error")
    end

    missing = grader.call(solution_path: "/nonexistent/solution.rb",
                          rule_id: "separate_select_map_vs_filter_map", option: "a")
    expect(missing.status).to eq("style_fail")
    expect(missing.failure_reason).to include("not readable")
  end
end
