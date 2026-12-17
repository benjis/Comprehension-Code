require "csv"

class OrderImporter
  def import(csv_text, repo)
    rows = parse_rows(csv_text)
    valid_orders = rows.filter_map { |row| build_order(row) }
    repo.insert_all!(valid_orders)
  end

  private

  def parse_rows(csv_text)
    CSV.parse(csv_text, headers: true)
  end

  def build_order(row)
    sku = row["sku"]
    qty = row["qty"].to_i
    return nil if sku.nil? || sku.empty? || qty <= 0

    { sku: sku, qty: qty }
  end
end
