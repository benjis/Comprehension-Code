module WebhookRouter
  def self.handle_webhook(payload, processor)
    data = payload[:data]
    if payload[:event] == "charge.succeeded" && data.is_a?(Hash)
      id = data[:id]
      amount = data[:amount]
      if data.key?(:id) && amount.is_a?(Integer)
        return processor.record_payment(id, amount)
      end
    end
    processor.log_unhandled(payload)
  end
end
