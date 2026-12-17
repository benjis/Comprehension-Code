# frozen_string_literal: true

module InvoiceNotifier
  extend self

  def notify_admin(invoice, mailer)
    if invoice.draft?
      return
    end

    if invoice.past_due?
      mailer.overdue(invoice)
    end
  end
end
