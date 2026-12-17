module ListPresenter
  def self.display_items(items, renderer)
    renderer.render_list(items) if items.any?
  end
end
