module ReceiptBuilder
  extend self

  def build_receipt(order_id, customer, total, receipt_class)
    receipt_class.new(
      order_id: order_id,
      customer: customer,
      total: total,
      issued_at: Time.now
    )
  end
end
