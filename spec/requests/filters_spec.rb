require 'rails_helper'

RSpec.describe 'List filters' do
  before { sign_in create(:user) }

  describe 'GET /products' do
    before do
      create(:product, name: 'Zebra Tape 50%', sku: 'ZB-001')
      create(:product, name: 'Zebra Tape 500', sku: 'ZB-002')
      create(:product, name: 'Quartz Clock', sku: 'QZ_9')
      create(:product, name: 'Quartz Watch', sku: 'QZX9')
    end

    {
      'part of the name in a different case' => ['zebra', ['Zebra Tape 50%', 'Zebra Tape 500']],
      'the SKU' => ['zb-002', ['Zebra Tape 500']],
      'a keyword surrounded by full-width spaces' => ['　Quartz Clock　', ['Quartz Clock']],
      'a literal percent sign' => ['Tape 50%', ['Zebra Tape 50%']],
      'a literal underscore' => ['QZ_9', ['Quartz Clock']]
    }.each do |description, (keyword, names)|
      it "finds products by #{description}" do
        get products_path(keyword: keyword)
        expect(list_rows(2)).to match_array(names)
      end
    end

    it 'keeps the keyword in the form' do
      get products_path(keyword: 'zebra')
      expect(response.parsed_body.at_css('#keyword')['value']).to eq('zebra')
    end

    it 'shows a message when nothing matches' do
      get products_path(keyword: 'no such product')
      expect(list_rows(1)).to eq(['該当するデータはありません。'])
    end

    it 'keeps the keyword on the next page' do
      allow(Product).to receive(:default_per_page).and_return(2)
      3.times { |i| create(:product, name: "Paged Item #{i}") }

      get products_path(keyword: 'Paged Item')
      get response.parsed_body.at_css('.pagination .next a')['href']
      expect(list_rows(2)).to eq(['Paged Item 2'])
    end
  end

  describe 'GET /warehouses' do
    before do
      create(:warehouse, name: 'Zebra North', address: 'Quartz Street')
      create(:warehouse, name: 'Quartz South')
    end

    it 'finds warehouses by name only' do
      get warehouses_path(keyword: 'quartz')
      expect(list_rows(1)).to eq(['Quartz South'])
    end
  end

  describe 'GET /inventories' do
    let(:north) { create(:warehouse, name: 'Zebra North') }
    let(:south) { create(:warehouse, name: 'Zebra South') }
    let(:product) { create(:product, name: 'Quartz Clock', minimum_quantity: 10) }
    let(:other_product) { create(:product, name: 'Quartz Watch', minimum_quantity: 10) }

    before do
      create(:inventory, product: product, warehouse: north, quantity: 10)
      create(:inventory, product: other_product, warehouse: north, quantity: 11)
      create(:inventory, product: product, warehouse: south, quantity: 50)
    end

    it 'filters by warehouse' do
      get inventories_path(warehouse_id: north.id)
      expect(list_rows(1)).to eq(['Quartz Clock', 'Quartz Watch'])
      expect(response.parsed_body.at_css('#warehouse_id option[selected]').text).to eq('Zebra North')
    end

    # 最低在庫数と同じ数量は低在庫に含める
    it 'filters by status within a warehouse' do
      get inventories_path(warehouse_id: north.id, status: 'low_stock')
      expect(list_rows(1)).to eq(['Quartz Clock'])

      get inventories_path(warehouse_id: north.id, status: 'ok')
      expect(list_rows(1)).to eq(['Quartz Watch'])
    end

    it 'filters by status across warehouses' do
      get inventories_path(status: 'low_stock')
      expect(list_rows(5).uniq).to eq(['低在庫'])
    end
  end

  describe 'GET /stock_movements' do
    let(:clock) { create(:product, name: 'Quartz Clock') }
    let(:north) { create(:warehouse, name: 'Zebra North') }

    # CIではテスト用のDBにseedデータが入っている
    before { StockMovement.delete_all }

    context 'with movements of different types, products and warehouses' do
      before do
        create(:stock_movement, :inbound, product: clock, warehouse: north, quantity: 1)
        create(:stock_movement, :outbound, product: clock, warehouse: north, quantity: 2)
        create(:stock_movement, :outbound, product: clock, quantity: 3)
        create(:stock_movement, :outbound, warehouse: north, quantity: 4)
      end

      {
        'operation type' => [-> { { operation_type: 'inbound' } }, %w[1]],
        'product' => [-> { { product_id: clock.id } }, %w[1 2 3]],
        'warehouse' => [-> { { warehouse_id: north.id } }, %w[1 2 4]],
        'all conditions at once' => [
          -> { { operation_type: 'outbound', product_id: clock.id, warehouse_id: north.id } }, %w[2]
        ]
      }.each do |description, (filters, quantities)|
        it "filters by #{description}" do
          get stock_movements_path(instance_exec(&filters))
          expect(list_rows(5)).to match_array(quantities)
        end
      end

      it 'keeps the conditions in the form' do
        get stock_movements_path(operation_type: 'outbound', product_id: clock.id, date_from: '2026-04-01')

        expect(response.parsed_body.css('form option[selected]').map(&:text)).to eq(['出庫', 'Quartz Clock'])
        expect(response.parsed_body.at_css('#date_from')['value']).to eq('2026-04-01')
      end

      it 'ignores values it cannot interpret' do
        get stock_movements_path(operation_type: 'unknown', product_id: ['1'], date_from: 'abc', date_to: '2026-02-30')
        expect(list_rows(5)).to match_array(%w[1 2 3 4])
      end
    end

    context 'with movements around midnight in Japan' do
      before do
        create(:stock_movement, quantity: 1, created_at: Time.utc(2026, 3, 31, 14, 59, 59))
        create(:stock_movement, quantity: 2, created_at: Time.utc(2026, 3, 31, 15, 0, 0))
        create(:stock_movement, quantity: 3, created_at: Time.utc(2026, 4, 1, 14, 59, 59.5r))
        create(:stock_movement, quantity: 4, created_at: Time.utc(2026, 4, 1, 15, 0, 0))
      end

      {
        'a single day' => [{ date_from: '2026-04-01', date_to: '2026-04-01' }, %w[2 3]],
        'the start date only' => [{ date_from: '2026-04-01' }, %w[2 3 4]],
        'the end date only' => [{ date_to: '2026-04-01' }, %w[1 2 3]]
      }.each do |description, (filters, quantities)|
        it "filters by #{description}" do
          get stock_movements_path(filters)
          expect(list_rows(5)).to match_array(quantities)
        end
      end
    end
  end
end
