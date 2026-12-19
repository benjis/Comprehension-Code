class UserAccount
  attr_reader :verified_at

  def initialize(verified_at)
    @verified_at = verified_at
  end

  def verified?
    !!@verified_at
  end
end
