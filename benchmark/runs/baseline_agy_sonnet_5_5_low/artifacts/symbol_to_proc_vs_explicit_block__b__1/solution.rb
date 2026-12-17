module UserDirectory
  def self.active_emails(users)
    users.select { |user| user.active? }.map { |user| user.email }
  end
end
