# frozen_string_literal: true

module ListPresenter
  extend self

  def display_items(items, renderer)
    unless items.empty?
      renderer.render_list(items)
    end
  end
end
