# frozen_string_literal: true

module UserDirectory
  module_function

  def active_emails(users)
    users.select(&:active?).map(&:email)
  end
end
