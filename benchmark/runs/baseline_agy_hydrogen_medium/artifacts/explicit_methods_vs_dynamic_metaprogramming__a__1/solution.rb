# Represents the status of an order and exposes explicit status predicates.
class OrderStatus
  def initialize(status)
    @status = status
  end

  def pending?
    @status == :pending
  end

  def paid?
    @status == :paid
  end

  def cancelled?
    @status == :cancelled
  end
end
