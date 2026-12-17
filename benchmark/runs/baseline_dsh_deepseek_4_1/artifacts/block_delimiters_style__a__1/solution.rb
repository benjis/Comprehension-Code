module OnboardingBatch
  def self.notify_and_collect_names(users, notifier)
    users.map do |user|
      notifier.sync_profile(user)
      notifier.send_welcome(user)
      user.name
    end
  end
end
