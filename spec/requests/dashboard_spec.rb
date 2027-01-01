require 'rails_helper'

RSpec.describe 'Dashboard' do
  include ActiveSupport::Testing::TimeHelpers

  let(:user) { create(:user) }

  before { sign_in user }

  describe 'GET /' do
    it 'returns success' do
      get root_path
      expect(response).to have_http_status(:ok)
    end

    it 'displays low stock products' do
      low = create(:product, name: 'Low Item', minimum_quantity: 20)
      create(:inventory, product: low, quantity: 5)

      get root_path
      expect(response.body).to include('Low Item')
    end

    it 'displays recent stock movements' do
      movement = create(:stock_movement, reason: 'Test shipment')

      get root_path
      expect(response.body).to include(movement.product.name)
    end

    it 'displays the time of recent stock movements in Japan time' do
      # CIではテスト用のDBにseedデータが入っていて、それより古い入出庫は一覧から押し出される
      StockMovement.delete_all
      create(:stock_movement, created_at: Time.utc(2026, 3, 31, 15, 30, 45))

      get root_path
      expect(response.body).to include('04/01 00:30')
    end
  end

  describe 'stock and movement overview' do
    # CIではテスト用のDBにseedデータが入っている
    before { [StockMovement, Inventory, Product, Warehouse].each(&:delete_all) }

    def rows(card_id)
      response.parsed_body.css("##{card_id} tbody tr").map { |row| row.css('td').map { |cell| cell.text.strip } }
    end

    it 'warns about products without stock separately from low stock' do
      north = create(:warehouse)
      create(:product, name: 'Never Stocked', sku: 'A-1', minimum_quantity: 0)
      create(:inventory, product: create(:product, name: 'Sold Out', sku: 'A-2'), quantity: 0)
      partly = create(:product, name: 'Partly Stocked', sku: 'A-3', minimum_quantity: 5)
      create(:inventory, product: partly, warehouse: north, quantity: 0)
      create(:inventory, product: partly, quantity: 5)
      create(:inventory, product: create(:product, name: 'Plenty'), warehouse: north, quantity: 100)

      get root_path

      expect(response.parsed_body.at_css('#out-of-stock h5').text).to eq('在庫がない商品（2件）')
      expect(rows('out-of-stock')).to eq([['A-1', 'Never Stocked', '0'], ['A-2', 'Sold Out', '10']])
      expect(rows('low-stock')).to eq([['A-3', 'Partly Stocked', '5', '5']])
    end

    it 'shows the total when the list of products without stock is cut off' do
      stub_const('DashboardController::LIST_LIMIT', 1)
      create_list(:product, 2)

      get root_path

      expect(rows('out-of-stock').size).to eq(1)
      expect(response.parsed_body.at_css('#out-of-stock').text).to include('（2件）', '先頭の1件を表示しています。')
    end

    it 'hides the warning when every product has stock' do
      create(:inventory)

      get root_path
      expect(response.parsed_body.at_css('#out-of-stock')).to be_nil
    end

    it 'summarizes the stock of each warehouse' do
      north = create(:warehouse, name: 'North')
      create(:warehouse, name: 'Empty')
      create(:inventory, warehouse: north, quantity: 30)
      create(:inventory, warehouse: north, quantity: 12)
      create(:inventory, quantity: 7, warehouse: create(:warehouse, name: 'South'))

      get root_path

      cards = response.parsed_body.css('#warehouse-summary .card').map { |card| card.css('h5, dd').map(&:text) }
      expect(cards).to eq([%w[Empty 0 0], %w[North 2 42], %w[South 1 7]])
    end

    it 'counts the movements of the last 7 days by day in Japan time' do
      midnight = Time.utc(2026, 4, 7, 15, 0, 0)
      create(:stock_movement, :inbound, quantity: 50, created_at: midnight)
      create_list(:stock_movement, 2, :outbound, created_at: midnight - 1.second)
      create(:stock_movement, :inbound, created_at: midnight - 6.days)
      create(:stock_movement, :inbound, created_at: midnight - 6.days - 1.second)

      travel_to(midnight + 1.hour) { get root_path }

      expect(rows('daily-counts')).to eq(
        [%w[04/08(水) 1 0], %w[04/07(火) 0 2], %w[04/06(月) 0 0], %w[04/05(日) 0 0],
         %w[04/04(土) 0 0], %w[04/03(金) 0 0], %w[04/02(木) 1 0]]
      )
      expect(response.parsed_body.at_css('#daily-counts tbody a')['href'])
        .to eq(stock_movements_path(date_from: '2026-04-08', date_to: '2026-04-08'))
    end
  end

  context 'when not authenticated' do
    before { sign_out user }

    it 'redirects to sign in' do
      get root_path
      expect(response).to redirect_to(new_user_session_path)
    end

    it 'asks to sign in in Japanese' do
      get root_path
      follow_redirect!
      expect(response.body).to include('ログインもしくはアカウント登録してください。', 'メールアドレス', 'パスワード')
    end
  end
end
