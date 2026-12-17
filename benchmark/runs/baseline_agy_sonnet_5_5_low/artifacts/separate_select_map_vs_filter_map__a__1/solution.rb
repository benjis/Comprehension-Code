module EmailExtractor
  def self.active_emails(users)
    users.select(&:active?).map(&:email)
  end
end
