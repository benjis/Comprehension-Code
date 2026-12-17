# frozen_string_literal: true

require 'csv'

# Parses CSV order data and persists valid order records to a repository.
class OrderImporter
  def import(csv_text, repo)
    rows = parse_rows(csv_text)
    orders = build_orders(rows)
    repo.insert_all!(orders)
  end

  private

  def parse_rows(csv_text)
    CSV.parse(csv_text.to_s, headers: true)
  end

  def build_orders(rows)
    rows.filter_map { |row| build_order(row) }
  end

  def build_order(row)
    sku = row['sku'].to_s.strip
    qty = row['qty'].to_i
    return nil unless valid_order?(sku, qty)

    { sku: sku, qty: qty }
  end

  def valid_order?(sku, qty)
    !sku.empty? && qty.positive?
  end
end
