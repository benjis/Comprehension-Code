# frozen_string_literal: true

require "csv"

class OrderImporter
  def import(csv_text, repo)
    rows = parse_rows(csv_text)
    orders = build_valid_orders(rows)
    repo.insert_all!(orders)
  end

  private

  def parse_rows(csv_text)
    CSV.parse(csv_text, headers: true)
  end

  def build_valid_orders(rows)
    rows.filter_map { |row| build_order(row) if valid_row?(row) }
  end

  def valid_row?(row)
    sku = row["sku"].to_s.strip
    !sku.empty? && row["qty"].to_i.positive?
  end

  def build_order(row)
    { sku: row["sku"].to_s.strip, qty: row["qty"].to_i }
  end
end
