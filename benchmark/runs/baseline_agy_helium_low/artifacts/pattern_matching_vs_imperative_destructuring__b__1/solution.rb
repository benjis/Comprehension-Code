# frozen_string_literal: true

module WebhookRouter
  module_function

  def handle_webhook(payload, processor)
    if payload.is_a?(Hash) && payload[:event] == "charge.succeeded"
      data = payload[:data]
      if data.is_a?(Hash) && data.key?(:id) && data[:amount].is_a?(Integer)
        return processor.record_payment(data[:id], data[:amount])
      end
    end

    processor.log_unhandled(payload)
  end
end
