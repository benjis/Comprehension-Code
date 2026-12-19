module WebhookRouter
  def self.handle_webhook(payload, processor)
    case payload
    in { event: "charge.succeeded", data: { id: id, amount: Integer => amount } }
      processor.record_payment(id, amount)
    else
      processor.log_unhandled(payload)
    end
  end
end
