module CsvHelper
  # ExcelはBOMがないとUTF-8と判定せず、日本語が文字化けする
  BOM = "\uFEFF".freeze

  # Excelなどは、これらで始まるセルを数式として実行する。日本語環境では全角の記号も対象になる
  FORMULA_PREFIXES = ['=', '+', '-', '@', '＝', '＋', '－', '＠', "\t", "\r", "\n"].freeze

  def csv_table(headers, rows)
    BOM + CSV.generate do |csv|
      csv << headers
      rows.each { |row| csv << row.map { |value| csv_cell(value) } }
    end
  end

  private

  def csv_cell(value)
    value.is_a?(String) && value.start_with?(*FORMULA_PREFIXES) ? "'#{value}" : value
  end
end
