require 'csv'

class OrderImporter
  def import(csv_text, repo)
    repo.insert_all!(build_orders(parse_rows(csv_text)))
  end

  private

  def parse_rows(csv_text)
    CSV.parse(csv_text, headers: true)
  end

  def build_orders(rows)
    rows.select { |row| valid?(row) }.map { |row| to_order(row) }
  end

  def valid?(row)
    !row['sku'].to_s.empty? && row['qty'].to_i > 0
  end

  def to_order(row)
    { sku: row['sku'], qty: row['qty'].to_i }
  end
end
