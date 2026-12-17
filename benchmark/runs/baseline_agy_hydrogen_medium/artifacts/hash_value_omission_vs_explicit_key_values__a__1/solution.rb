# frozen_string_literal: true

module ReceiptBuilder
  extend self

  def build_receipt(order_id, customer, total, receipt_class)
    receipt_class.new(order_id:, customer:, total:, issued_at: Time.now)
  end
end
