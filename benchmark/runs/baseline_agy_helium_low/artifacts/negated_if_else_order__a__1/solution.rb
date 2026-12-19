module VerificationRouter
  def self.route_user(user, app)
    if user.verified?
      app.grant_full_access
    else
      app.show_verification_banner
    end
  end
end
