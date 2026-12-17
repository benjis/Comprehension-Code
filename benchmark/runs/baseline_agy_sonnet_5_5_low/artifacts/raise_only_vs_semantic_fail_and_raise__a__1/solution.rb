class Wallet
  def initialize(balance, gateway)
    @balance = balance
    @gateway = gateway
  end

  def withdraw(amount)
    raise ArgumentError, 'Insufficient funds' if amount > @balance

    begin
      @gateway.debit(amount)
    rescue RuntimeError
      @gateway.rollback
      raise
    end
  end
end
