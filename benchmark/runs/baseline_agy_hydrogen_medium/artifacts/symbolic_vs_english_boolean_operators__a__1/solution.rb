# frozen_string_literal: true

module ProfileLoader
  extend self

  def load_profile(id, repo, serializer)
    user = repo.find_by_id(id)
    return nil if user.nil?

    serializer.serialize(user)
  end
end
