# frozen_string_literal: true

module UserDirectory
  extend self

  # Returns an Array of emails for all active users.
  def active_emails(users)
    users.select { |user| user.active? }.map { |user| user.email }
  end
end
