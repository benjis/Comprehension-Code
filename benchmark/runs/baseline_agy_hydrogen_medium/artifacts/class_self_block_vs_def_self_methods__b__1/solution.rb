# frozen_string_literal: true

# Generates formatted invoice numbers from a sequence value.
class InvoiceNumber
  def self.next_for(seq)
    "INV-#{format_seq(seq)}"
  end

  def self.format_seq(seq)
    seq.to_s.rjust(6, '0')
  end
  private_class_method :format_seq
end
