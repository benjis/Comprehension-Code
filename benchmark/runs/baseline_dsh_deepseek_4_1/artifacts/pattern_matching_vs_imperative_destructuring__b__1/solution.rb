module WebhookRouter
  def self.handle_webhook(payload, processor)
    data = payload.is_a?(Hash) ? payload[:data] : nil
    event = payload.is_a?(Hash) ? payload[:event] : nil

    if event == "charge.succeeded" &&
       data.is_a?(Hash) &&
       data.key?(:id) &&
       data[:amount].is_a?(Integer)
      processor.record_payment(data[:id], data[:amount])
    else
      processor.log_unhandled(payload)
    end
  end
end
