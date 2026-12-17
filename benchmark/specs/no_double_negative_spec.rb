# frozen_string_literal: true

load ENV.fetch("SOLUTION_PATH")

RSpec.describe "no_double_negative" do
  it "renders non-empty list and does nothing for empty list" do
    rendered = []
    renderer = Object.new
    renderer.define_singleton_method(:render_list) { |items| rendered << items }

    ListPresenter.display_items([], renderer)
    expect(rendered).to eq([])

    ListPresenter.display_items(["a"], renderer)
    expect(rendered).to eq([["a"]])
  end
end
