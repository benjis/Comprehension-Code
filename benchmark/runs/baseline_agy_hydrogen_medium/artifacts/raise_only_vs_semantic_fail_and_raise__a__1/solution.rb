# frozen_string_literal: true

class Wallet
  attr_reader :balance

  def initialize(balance, gateway)
    @balance = balance
    @gateway = gateway
  end

  def withdraw(amount)
    raise ArgumentError, "Insufficient funds" if amount > @balance

    @gateway.debit(amount)
    @balance -= amount
  rescue RuntimeError
    @gateway.rollback
    raise
  end
end
