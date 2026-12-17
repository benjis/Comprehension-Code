# frozen_string_literal: true

module ListPresenter
  extend self

  # Renders items when the list is non-empty.
  def display_items(items, renderer)
    renderer.render_list(items) if items.any?
  end
end
