# frozen_string_literal: true

# Represents a subscription with a status.
class Subscription
  def initialize(status)
    @status = status
  end

  def active?
    @status == :active
  end

  alias enabled? active?
end
