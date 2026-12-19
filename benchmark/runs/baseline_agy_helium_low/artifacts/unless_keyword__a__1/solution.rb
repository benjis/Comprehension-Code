module AccessGate
  module_function

  def check_access(user, controller)
    controller.redirect_to_login if user.inactive?
  end
end
