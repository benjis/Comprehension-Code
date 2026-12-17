# Extracts email addresses for active users.
module EmailExtractor
  extend self

  # Returns an Array of emails belonging to active users.
  def active_emails(users)
    users.select(&:active?).map(&:email)
  end
end
