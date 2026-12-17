module AccessGate
  def self.check_access(user, controller)
    if user.inactive?
      controller.redirect_to_login
    end
  end
end
