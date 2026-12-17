module ReceiptBuilder
  def self.build_receipt(order_id, customer, total, receipt_class)
    issued_at = Time.now
    receipt_class.new(order_id:, customer:, total:, issued_at:)
  end
end
