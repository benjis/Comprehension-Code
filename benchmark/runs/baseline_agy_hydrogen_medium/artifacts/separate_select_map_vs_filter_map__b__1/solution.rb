# frozen_string_literal: true

module EmailExtractor
  extend self

  # Returns an array of emails for active users in a single pass.
  def active_emails(users)
    users.filter_map { |user| user.email if user.active? }
  end
end
