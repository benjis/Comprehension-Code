# frozen_string_literal: true

class Money
  attr_reader :cents

  def initialize(cents)
    @cents = cents
  end

  def zero? = @cents == 0

  def positive? = @cents > 0

  def to_dollars = @cents / 100.0
end
