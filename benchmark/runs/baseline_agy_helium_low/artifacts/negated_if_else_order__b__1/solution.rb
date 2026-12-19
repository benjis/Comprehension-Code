module VerificationRouter
  def route_user(user, app)
    if !user.verified?
      app.show_verification_banner
    else
      app.grant_full_access
    end
  end

  module_function :route_user
end
