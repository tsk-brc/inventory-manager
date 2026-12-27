require 'rails_helper'

RSpec.describe 'StockMovements' do
  let(:user) { create(:user) }

  before { sign_in user }

  describe 'GET /stock_movements' do
    it 'returns success' do
      get stock_movements_path
      expect(response).to have_http_status(:ok)
    end

    it 'displays the recorded time in Japan time' do
      # CIではテスト用のDBにseedデータが入っていて、それより古い入出庫は一覧から押し出される
      StockMovement.delete_all
      create(:stock_movement, created_at: Time.utc(2026, 3, 31, 15, 30, 45))

      get stock_movements_path
      expect(response.body).to include('2026-04-01 00:30')
    end
  end

  describe 'GET /stock_movements/:id' do
    it 'returns success' do
      movement = create(:stock_movement)
      get stock_movement_path(movement)
      expect(response).to have_http_status(:ok)
    end

    it 'displays the recorded time in Japan time' do
      movement = create(:stock_movement, created_at: Time.utc(2026, 3, 31, 15, 30, 45))

      get stock_movement_path(movement)
      expect(response.body).to include('2026-04-01 00:30:45')
    end
  end

  describe 'GET /stock_movements/new' do
    it 'returns success' do
      get new_stock_movement_path
      expect(response).to have_http_status(:ok)
    end
  end

  describe 'POST /stock_movements' do
    let(:product) { create(:product) }
    let(:warehouse) { create(:warehouse) }

    it 'creates an inbound movement and updates inventory' do
      params = {
        stock_movement: {
          product_id: product.id,
          warehouse_id: warehouse.id,
          quantity: 50,
          operation_type: 'inbound',
          reason: 'Restock'
        }
      }

      expect { post stock_movements_path, params: params }.to change(StockMovement, :count).by(1)
      expect(response).to redirect_to(StockMovement.last)
      expect(flash[:notice]).to eq('入出庫を記録しました。')

      inventory = Inventory.find_by(product: product, warehouse: warehouse)
      expect(inventory.quantity).to eq(50)
    end

    it 'renders new on insufficient stock for outbound' do
      create(:inventory, product: product, warehouse: warehouse, quantity: 5)

      params = {
        stock_movement: {
          product_id: product.id,
          warehouse_id: warehouse.id,
          quantity: 100,
          operation_type: 'outbound',
          reason: 'Order'
        }
      }

      post stock_movements_path, params: params
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include('在庫が不足しています（現在: 5、出庫: 100）')
    end

    it 'lists the missing fields in Japanese' do
      post stock_movements_path, params: { stock_movement: { quantity: 1 } }
      expect(flash[:alert]).to include('商品を入力してください、倉庫を入力してください', '種別を入力してください')
    end

    it 'shows each error next to its field' do
      post stock_movements_path, params: { stock_movement: { quantity: 0 } }

      expect(field_error('stock_movement_operation_type')).to eq('種別を入力してください')
      expect(field_error('stock_movement_product_id')).to eq('商品を入力してください')
      expect(field_error('stock_movement_warehouse_id')).to eq('倉庫を入力してください')
      expect(field_error('stock_movement_quantity')).to eq('数量は0より大きい値にしてください')
      expect(invalid_field_ids).not_to include('stock_movement_reason')
    end
  end

  context 'when not authenticated' do
    let!(:inventory) { create(:inventory) }
    let(:params) do
      { stock_movement: { product_id: inventory.product_id, warehouse_id: inventory.warehouse_id,
                          quantity: 1, operation_type: 'inbound' } }
    end

    before { sign_out user }

    {
      'GET /stock_movements' => -> { get stock_movements_path },
      'GET /stock_movements/:id' => -> { get stock_movement_path(create(:stock_movement)) },
      'GET /stock_movements/new' => -> { get new_stock_movement_path },
      'POST /stock_movements' => -> { post stock_movements_path, params: params }
    }.each do |action, request|
      it "redirects #{action} to sign in" do
        instance_exec(&request)
        expect(response).to redirect_to(new_user_session_path)
      end
    end
  end
end
