module ListPresenter
  def self.display_items(items, renderer)
    unless items.empty?
      renderer.render_list(items)
    end
  end
end
