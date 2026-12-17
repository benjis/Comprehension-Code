module ListPresenter
  def self.display_items(items, renderer)
    renderer.render_list(items) unless items.empty?
  end
end
