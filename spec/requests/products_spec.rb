require 'rails_helper'

RSpec.describe 'Products' do
  let(:user) { create(:user) }

  before { sign_in user }

  describe 'GET /products' do
    it 'returns success' do
      get products_path
      expect(response).to have_http_status(:ok)
    end
  end

  describe 'GET /products/:id' do
    it 'returns success' do
      product = create(:product)
      get product_path(product)
      expect(response).to have_http_status(:ok)
    end

    it 'displays the time of recent stock movements in Japan time' do
      movement = create(:stock_movement, created_at: Time.utc(2026, 3, 31, 15, 30, 45))

      get product_path(movement.product)
      expect(response.body).to include('2026-04-01 00:30')
    end
  end

  describe 'GET /products/new' do
    it 'returns success' do
      get new_product_path
      expect(response).to have_http_status(:ok)
      expect(invalid_field_ids).to be_empty
    end
  end

  describe 'POST /products' do
    let(:valid_params) { { product: attributes_for(:product) } }

    it 'creates a product and redirects' do
      expect { post products_path, params: valid_params }.to change(Product, :count).by(1)
      expect(response).to redirect_to(Product.last)
      expect(flash[:notice]).to eq('商品を登録しました。')
    end

    it 'renders new on invalid params' do
      post products_path, params: { product: { name: '' } }
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include('商品に', '個のエラーが発生しました', '商品名を入力してください')
    end

    it 'shows each error next to its field' do
      create(:product, sku: 'DUP-001')
      post products_path, params: { product: { name: '', sku: 'DUP-001', minimum_quantity: -1 } }

      expect(field_error('product_name')).to eq('商品名を入力してください')
      expect(field_error('product_sku')).to eq('SKUはすでに存在します')
      expect(field_error('product_minimum_quantity')).to eq('最低在庫数は0以上の値にしてください')
      expect(invalid_field_ids).not_to include('product_description')
    end
  end

  describe 'PATCH /products/:id' do
    let!(:product) { create(:product) }

    it 'updates and redirects' do
      patch product_path(product), params: { product: { name: 'Updated' } }
      expect(response).to redirect_to(product)
      expect(product.reload.name).to eq('Updated')
    end

    it 'shows the error next to its field on invalid params' do
      patch product_path(product), params: { product: { name: '' } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(field_error('product_name')).to eq('商品名を入力してください')
      expect(invalid_field_ids).to eq(['product_name'])
    end
  end

  describe 'DELETE /products/:id' do
    let!(:product) { create(:product) }

    it 'deletes and redirects' do
      expect { delete product_path(product) }.to change(Product, :count).by(-1)
      expect(response).to redirect_to(products_url)
    end

    context 'when it has stock movements' do
      let!(:inventory) { create(:inventory, product: product) }

      before { create(:stock_movement, product: inventory.product, warehouse: inventory.warehouse) }

      it 'keeps the product and shows the reason' do
        expect { delete product_path(product) }.not_to change(Product, :count)
        expect(response).to redirect_to(product)
        expect(flash[:alert]).to eq('入出庫の記録が存在しているので削除できません')
      end

      # 在庫は入出庫の有無を調べる前に削除されるので、ロールバックされないと在庫だけが消える
      it 'keeps the inventory' do
        expect { delete product_path(product) }.not_to change(Inventory, :count)
        expect(inventory.reload.quantity).to eq(100)
      end
    end
  end

  context 'when not authenticated' do
    let!(:product) { create(:product) }

    before { sign_out user }

    {
      'GET /products' => -> { get products_path },
      'GET /products/:id' => -> { get product_path(product) },
      'GET /products/new' => -> { get new_product_path },
      'GET /products/:id/edit' => -> { get edit_product_path(product) },
      'POST /products' => -> { post products_path, params: { product: attributes_for(:product) } },
      'PATCH /products/:id' => -> { patch product_path(product), params: { product: { name: 'Updated' } } },
      'DELETE /products/:id' => -> { delete product_path(product) }
    }.each do |action, request|
      it "redirects #{action} to sign in" do
        instance_exec(&request)
        expect(response).to redirect_to(new_user_session_path)
      end
    end

    it 'does not create, update or delete a product' do
      expect do
        post products_path, params: { product: attributes_for(:product) }
        patch product_path(product), params: { product: { name: 'Updated' } }
        delete product_path(product)
      end.not_to(change { Product.order(:id).pluck(:id, :name) })
    end
  end
end
