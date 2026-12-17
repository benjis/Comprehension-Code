module ListPresenter
  def self.display_items(items, renderer)
    if items.any?
      renderer.render_list(items)
    end
  end
end
