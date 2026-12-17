require "csv"

class OrderImporter
  def import(csv_text, repo)
    rows = []
    CSV.parse(csv_text, headers: true) do |row|
      sku = row["sku"].to_s.strip
      qty = row["qty"].to_i
      next if sku.empty? || qty <= 0

      rows << { sku: sku, qty: qty }
    end
    repo.insert_all!(rows)
  end
end
