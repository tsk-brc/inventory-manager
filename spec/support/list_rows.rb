module ListRowHelpers
  # 絞り込みの選択肢にも商品名や倉庫名が並ぶので、結果は表の行だけで確かめる
  def list_rows(column)
    response.parsed_body.css("tbody tr td:nth-child(#{column})").map { |cell| cell.text.strip }
  end
end

RSpec.configure do |config|
  config.include ListRowHelpers, type: :request
end
