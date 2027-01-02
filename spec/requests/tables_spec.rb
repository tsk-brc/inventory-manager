require 'rails_helper'

RSpec.describe 'Tables' do
  let(:inventory) { create(:inventory, quantity: 5, product: create(:product, minimum_quantity: 10)) }
  let(:product) { inventory.product }
  let(:warehouse) { inventory.warehouse }

  before do
    # CIではテスト用のDBにseedデータが入っていて、作った入出庫や低在庫の商品が表に出ないことがある
    StockMovement.delete_all
    create(:stock_movement, :outbound, product: product, warehouse: warehouse)
    # 在庫がない商品の表は、該当する商品があるときだけ表示される
    create(:product)
    sign_in create(:user, :admin)
  end

  {
    'dashboard' => [4, -> { root_path }],
    'product list' => [1, -> { products_path }],
    'product' => [2, -> { product_path(product) }],
    'warehouse list' => [1, -> { warehouses_path }],
    'warehouse' => [2, -> { warehouse_path(warehouse) }],
    'inventory list' => [1, -> { inventories_path }],
    'stock movement list' => [1, -> { stock_movements_path }],
    'user list' => [1, -> { users_path }]
  }.each do |page, (count, path)|
    it "can scroll horizontally on the #{page} page" do
      get instance_exec(&path)

      expect(response.parsed_body.css('table').size).to eq(count)
      expect(response.parsed_body.css('.table-responsive > table').size).to eq(count)
    end
  end

  it 'uses different badges for low stock and outbound movements' do
    get inventories_path
    expect(response.parsed_body.at_css('.badge-low-stock').text).to eq('低在庫')

    get stock_movements_path
    expect(response.parsed_body.at_css('.badge-outbound').text).to eq('出庫')
  end
end
