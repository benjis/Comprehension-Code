class Money
  def initialize(cents)
    @cents = cents
  end

  def zero?
    @cents == 0
  end

  def positive?
    @cents > 0
  end

  def to_dollars
    @cents / 100.0
  end
end
