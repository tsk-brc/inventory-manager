require 'rails_helper'

RSpec.describe 'Warehouses' do
  let(:user) { create(:user) }

  before { sign_in user }

  describe 'GET /warehouses' do
    it 'returns success' do
      get warehouses_path
      expect(response).to have_http_status(:ok)
    end
  end

  describe 'GET /warehouses/:id' do
    it 'returns success' do
      warehouse = create(:warehouse)
      get warehouse_path(warehouse)
      expect(response).to have_http_status(:ok)
    end

    it 'displays the time of recent stock movements in Japan time' do
      movement = create(:stock_movement, created_at: Time.utc(2026, 3, 31, 15, 30, 45))

      get warehouse_path(movement.warehouse)
      expect(response.body).to include('2026-04-01 00:30')
    end
  end

  describe 'POST /warehouses' do
    it 'creates a warehouse and redirects' do
      expect do
        post warehouses_path, params: { warehouse: attributes_for(:warehouse) }
      end.to change(Warehouse, :count).by(1)
      expect(response).to redirect_to(Warehouse.last)
      expect(flash[:notice]).to eq('倉庫を登録しました。')
    end

    it 'renders new on invalid params' do
      post warehouses_path, params: { warehouse: { name: '' } }
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include('倉庫に', '個のエラーが発生しました', '倉庫名を入力してください')
    end

    it 'shows the error next to its field' do
      create(:warehouse, name: '東京倉庫')
      post warehouses_path, params: { warehouse: { name: '東京倉庫' } }

      expect(field_error('warehouse_name')).to eq('倉庫名はすでに存在します')
      expect(invalid_field_ids).to eq(['warehouse_name'])
    end
  end

  describe 'PATCH /warehouses/:id' do
    let!(:warehouse) { create(:warehouse) }

    it 'updates and redirects' do
      patch warehouse_path(warehouse), params: { warehouse: { name: 'Updated' } }
      expect(response).to redirect_to(warehouse)
      expect(warehouse.reload.name).to eq('Updated')
    end

    it 'shows the error next to its field on invalid params' do
      patch warehouse_path(warehouse), params: { warehouse: { name: '' } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(field_error('warehouse_name')).to eq('倉庫名を入力してください')
      expect(invalid_field_ids).to eq(['warehouse_name'])
    end
  end

  describe 'DELETE /warehouses/:id' do
    let!(:warehouse) { create(:warehouse) }

    it 'deletes and redirects' do
      expect { delete warehouse_path(warehouse) }.to change(Warehouse, :count).by(-1)
      expect(response).to redirect_to(warehouses_url)
    end

    context 'when it has stock movements' do
      let!(:inventory) { create(:inventory, warehouse: warehouse) }

      before { create(:stock_movement, product: inventory.product, warehouse: inventory.warehouse) }

      it 'keeps the warehouse and shows the reason' do
        expect { delete warehouse_path(warehouse) }.not_to change(Warehouse, :count)
        expect(response).to redirect_to(warehouse)
        expect(flash[:alert]).to eq('入出庫の記録が存在しているので削除できません')
      end

      # 在庫は入出庫の有無を調べる前に削除されるので、ロールバックされないと在庫だけが消える
      it 'keeps the inventory' do
        expect { delete warehouse_path(warehouse) }.not_to change(Inventory, :count)
        expect(inventory.reload.quantity).to eq(100)
      end
    end
  end

  context 'when not authenticated' do
    let!(:warehouse) { create(:warehouse) }

    before { sign_out user }

    {
      'GET /warehouses' => -> { get warehouses_path },
      'GET /warehouses/:id' => -> { get warehouse_path(warehouse) },
      'GET /warehouses/new' => -> { get new_warehouse_path },
      'GET /warehouses/:id/edit' => -> { get edit_warehouse_path(warehouse) },
      'POST /warehouses' => -> { post warehouses_path, params: { warehouse: attributes_for(:warehouse) } },
      'PATCH /warehouses/:id' => -> { patch warehouse_path(warehouse), params: { warehouse: { name: 'Updated' } } },
      'DELETE /warehouses/:id' => -> { delete warehouse_path(warehouse) }
    }.each do |action, request|
      it "redirects #{action} to sign in" do
        instance_exec(&request)
        expect(response).to redirect_to(new_user_session_path)
      end
    end

    it 'does not create, update or delete a warehouse' do
      expect do
        post warehouses_path, params: { warehouse: attributes_for(:warehouse) }
        patch warehouse_path(warehouse), params: { warehouse: { name: 'Updated' } }
        delete warehouse_path(warehouse)
      end.not_to(change { Warehouse.order(:id).pluck(:id, :name) })
    end
  end
end
