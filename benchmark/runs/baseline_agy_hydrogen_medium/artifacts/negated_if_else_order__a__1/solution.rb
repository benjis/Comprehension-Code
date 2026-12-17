module VerificationRouter
  extend self

  # Routes the user based on verification status.
  def route_user(user, app)
    if user.verified?
      app.grant_full_access
    else
      app.show_verification_banner
    end
  end
end
