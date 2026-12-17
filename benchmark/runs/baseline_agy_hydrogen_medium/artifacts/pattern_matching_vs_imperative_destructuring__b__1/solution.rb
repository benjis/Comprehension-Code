module WebhookRouter
  extend self

  # Routes incoming webhook payloads to the appropriate processor method.
  def handle_webhook(payload, processor)
    if payload.is_a?(Hash) && payload[:event] == "charge.succeeded"
      data = payload[:data]
      if data.is_a?(Hash)
        id = data[:id]
        amount = data[:amount]
        if !id.nil? && amount.is_a?(Integer)
          return processor.record_payment(id, amount)
        end
      end
    end

    processor.log_unhandled(payload)
  end
end
