# frozen_string_literal: true

class UserAccount
  def initialize(verified_at)
    @verified_at = verified_at
  end

  def verified?
    !@verified_at.nil?
  end
end
