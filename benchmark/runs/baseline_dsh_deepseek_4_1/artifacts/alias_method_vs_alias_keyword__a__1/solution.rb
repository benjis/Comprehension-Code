# frozen_string_literal: true

class Subscription
  def initialize(status)
    @status = status
  end

  def active?
    @status == :active
  end

  alias_method :enabled?, :active?
end
