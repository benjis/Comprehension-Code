# frozen_string_literal: true

module EmailExtractor
  module_function

  def active_emails(users)
    users.filter_map { |user| user.email if user.active? }
  end
end
