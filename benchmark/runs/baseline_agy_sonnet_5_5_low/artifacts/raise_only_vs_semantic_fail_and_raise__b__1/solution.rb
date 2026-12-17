class Wallet
  def initialize(balance, gateway)
    @balance = balance
    @gateway = gateway
  end

  def withdraw(amount)
    fail ArgumentError, 'Insufficient funds' if amount > @balance

    begin
      @gateway.debit(amount)
    rescue RuntimeError
      @gateway.rollback
      raise
    end
    @balance -= amount
  end
end
