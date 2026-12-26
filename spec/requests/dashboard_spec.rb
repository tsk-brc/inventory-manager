require 'rails_helper'

RSpec.describe 'Dashboard' do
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
