# frozen_string_literal: true

module OnboardingBatch
  extend self

  def notify_and_collect_names(users, notifier)
    users.each do |user|
      notifier.sync_profile(user)
      notifier.send_welcome(user)
    end

    users.map { |user| user.name }
  end
end
