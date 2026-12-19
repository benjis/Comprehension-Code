# frozen_string_literal: true

module EmailExtractor
  module_function

  def active_emails(users)
    active_users = users.select(&:active?)
    active_users.map(&:email)
  end
end
