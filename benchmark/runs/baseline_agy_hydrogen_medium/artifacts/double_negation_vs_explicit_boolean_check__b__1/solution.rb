# Represents a user account with an optional verification timestamp.
class UserAccount
  attr_reader :verified_at

  # Initializes a UserAccount with an optional verification timestamp.
  def initialize(verified_at = nil)
    @verified_at = verified_at
  end

  # Returns true when verified_at is present, false when nil.
  def verified?
    !@verified_at.nil?
  end
end
