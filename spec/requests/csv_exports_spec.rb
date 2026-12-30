require 'rails_helper'

RSpec.describe 'CSV exports' do
  include ActiveSupport::Testing::TimeHelpers

  let(:user) { create(:user) }
  let(:north) { create(:warehouse, name: 'Zebra North') }
  let(:clock) { create(:product, name: 'Quartz Clock', sku: 'QZ-1', minimum_quantity: 10) }
  let(:watch) { create(:product, name: 'Quartz Watch', sku: 'QZ-2', minimum_quantity: 10) }

  def csv_rows
    CSV.parse(response.body.dup.force_encoding('UTF-8').delete_prefix("\uFEFF"))
  end

  def table_rows(columns)
    response.parsed_body.css('table tr').map { |row| row.css('th, td').first(columns).map { |cell| cell.text.strip } }
  end

  # 画面のリンクをたどり、絞り込みの条件がCSVに引き継がれることも確かめる
  def download_csv
    href = response.parsed_body.at_xpath('//a[text()="CSVダウンロード"]')['href']
    # .csvで終わらないパスは、Turboがページの移動とみなして先に読み込む
    expect(URI(href).path).to end_with('.csv')
    get href
  end

  context 'when signed in' do
    before do
      # CIではテスト用のDBにseedデータが入っている
      [StockMovement, Inventory, Product].each(&:delete_all)
      sign_in user

      create(:inventory, product: clock, warehouse: north, quantity: 10)
      create(:inventory, product: clock, quantity: 5)
      create(:inventory, product: watch, warehouse: north, quantity: 0)
      create(:product, name: 'Desk Lamp', sku: 'DL-1', minimum_quantity: 0)
    end

    it 'exports the products shown on the page' do
      get products_path(keyword: 'quartz')
      table = table_rows(5)
      download_csv

      expect(csv_rows).to eq(table)
      expect(csv_rows).to eq([%w[SKU 商品名 最低在庫数 合計在庫数 状態],
                              ['QZ-1', 'Quartz Clock', '10', '15', '正常'],
                              ['QZ-2', 'Quartz Watch', '10', '0', '低在庫']])
    end

    it 'exports the inventories shown on the page' do
      create(:inventory, product: create(:product, name: 'Quartz Timer', sku: 'QZ-3', minimum_quantity: 1),
                         warehouse: north, quantity: 2)

      get inventories_path(warehouse_id: north.id, status: 'low_stock')
      table = table_rows(5)
      download_csv

      expect(csv_rows).to eq(table)
      expect(csv_rows).to eq([%w[商品名 SKU 倉庫名 在庫数 状態],
                              ['Quartz Clock', 'QZ-1', 'Zebra North', '10', '低在庫'],
                              ['Quartz Watch', 'QZ-2', 'Zebra North', '0', '低在庫']])
    end

    it 'exports the stock movements shown on the page' do
      attributes = { product: clock, warehouse: north, user: user }
      create(:stock_movement, :inbound, **attributes, quantity: 7, created_at: Time.utc(2026, 3, 31, 15, 0))
      create(:stock_movement, :outbound, **attributes, quantity: 3, created_at: Time.utc(2026, 4, 1, 1, 30))
      create(:stock_movement, :inbound, **attributes, quantity: 9, created_at: Time.utc(2026, 4, 1, 15, 0))

      get stock_movements_path(product_id: clock.id, date_from: '2026-04-01', date_to: '2026-04-01')
      table = table_rows(6)
      download_csv

      expect(csv_rows).to eq(table)
      expect(csv_rows).to eq([%w[日時 種別 商品 倉庫 数量 担当者],
                              ['2026-04-01 10:30', '出庫', 'Quartz Clock', 'Zebra North', '3', user.email],
                              ['2026-04-01 00:00', '入庫', 'Quartz Clock', 'Zebra North', '7', user.email]])
    end

    it 'exports every page' do
      allow(Product).to receive(:default_per_page).and_return(1)

      get products_path(keyword: 'quartz', page: 2)
      expect(list_rows(2)).to eq(['Quartz Watch'])

      download_csv
      expect(csv_rows.drop(1).map(&:second)).to eq(['Quartz Clock', 'Quartz Watch'])
    end

    it 'exports only the headers when nothing matches' do
      get products_path(keyword: 'no such product', format: :csv)
      expect(csv_rows).to eq([%w[SKU 商品名 最低在庫数 合計在庫数 状態]])
    end

    it 'sends a dated UTF-8 file that Excel can open' do
      travel_to Time.utc(2026, 4, 1, 15, 0) do
        get products_path(format: :csv)
      end

      expect(response.headers['Content-Type']).to eq('text/csv; charset=utf-8')
      expect(response.headers['Content-Disposition']).to start_with('attachment;')
        .and include("filename*=UTF-8''#{ERB::Util.url_encode('商品一覧_20260402.csv')}")
      expect(response.body.b).to start_with("\xEF\xBB\xBF".b)
    end

    ['=1+1', '+1', '-1', '@SUM(1)', '＝1+1', "\t=1+1"].each do |name|
      it "keeps spreadsheets from running #{name.inspect} as a formula" do
        clock.update!(name: name)
        get products_path(keyword: 'QZ-1', format: :csv)
        expect(csv_rows.last.second).to eq("'#{name}")
      end
    end

    it 'does not run extra queries for each product' do
      count = -> { capture_queries { get products_path(format: :csv) } }
      count.call
      before = count.call
      create_list(:inventory, 3)

      expect(count.call).to eq(before)
    end
  end

  %w[/products.csv /inventories.csv /stock_movements.csv].each do |path|
    it "does not send #{path} without signing in" do
      clock
      get path
      expect(response).to have_http_status(:unauthorized)
      expect(response.body).not_to include('Quartz Clock')
    end
  end

  def capture_queries(&)
    count = 0
    counter = ->(*, payload) { count += 1 unless payload[:name].in?(%w[SCHEMA TRANSACTION]) }
    ActiveSupport::Notifications.subscribed(counter, 'sql.active_record', &)
    count
  end
end
