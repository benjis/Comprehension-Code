module EmailExtractor
  def self.active_emails(users)
    users.filter_map { |user| user.email if user.active? }
  end
end
