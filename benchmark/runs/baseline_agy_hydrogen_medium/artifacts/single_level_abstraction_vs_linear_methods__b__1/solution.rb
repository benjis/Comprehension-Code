# frozen_string_literal: true

require "csv"

# Imports valid order line items from CSV text into a repository.
class OrderImporter
  def import(csv_text, repo)
    records = []

    CSV.parse(csv_text, headers: true) do |row|
      sku = row["sku"].to_s.strip
      qty = row["qty"].to_i
      next if sku.empty? || qty <= 0

      records << { sku: sku, qty: qty }
    end

    repo.insert_all!(records)
  end
end
