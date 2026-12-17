# frozen_string_literal: true

class InvoiceNumber
  class << self
    def next_for(seq)
      "INV-#{format_seq(seq)}"
    end

    private

    def format_seq(seq)
      seq.to_s.rjust(6, "0")
    end
  end
end
