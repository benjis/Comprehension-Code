# frozen_string_literal: true

module AccessGate
  extend self

  def check_access(user, controller)
    controller.redirect_to_login unless user.active?
  end
end
