# frozen_string_literal: true

module WebhookRouter
  extend self

  def handle_webhook(payload, processor)
    case payload
    in { event: "charge.succeeded", data: { id:, amount: Integer => amount } }
      processor.record_payment(id, amount)
    else
      processor.log_unhandled(payload)
    end
  end
end
