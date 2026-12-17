module InvoiceNotifier
  def self.notify_admin(invoice, mailer)
    if !invoice.draft?
      if invoice.past_due?
        mailer.overdue(invoice)
      end
    end
  end
end
