module VerificationRouter
  extend self

  # Routes a user based on verification status, handling unverified users first.
  def route_user(user, app)
    if !user.verified?
      app.show_verification_banner
    else
      app.grant_full_access
    end
  end
end
