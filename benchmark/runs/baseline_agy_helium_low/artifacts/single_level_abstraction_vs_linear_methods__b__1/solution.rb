# frozen_string_literal: true

require 'csv'

class OrderImporter
  def import(csv_text, repo)
    rows = CSV.parse(csv_text, headers: true).filter_map do |row|
      sku = row['sku']&.strip
      qty = row['qty'].to_i
      next if sku.nil? || sku.empty? || qty <= 0

      { sku: sku, qty: qty }
    end

    repo.insert_all!(rows)
  end
end
