module InvoiceNotifier
  def self.notify_admin(invoice, mailer)
    return if invoice.draft?

    mailer.overdue(invoice) if invoice.past_due?
  end
end
