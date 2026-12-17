class Wallet
  def initialize(balance, gateway)
    @balance = balance
    @gateway = gateway
  end

  def withdraw(amount)
    if amount > @balance
      raise ArgumentError, "Insufficient funds"
    end

    begin
      @gateway.debit(amount)
    rescue RuntimeError
      @gateway.rollback
      raise
    end
  end
end
