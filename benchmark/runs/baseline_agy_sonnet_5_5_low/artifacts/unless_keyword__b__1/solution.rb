module AccessGate
  def self.check_access(user, controller)
    controller.redirect_to_login unless user.active?
  end
end
