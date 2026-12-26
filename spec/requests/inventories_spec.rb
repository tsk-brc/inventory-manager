require 'rails_helper'

RSpec.describe 'Inventories' do
  let(:user) { create(:user) }

  before { sign_in user }

  describe 'GET /inventories' do
    it 'returns success' do
      create(:inventory)
      get inventories_path
      expect(response).to have_http_status(:ok)
    end
  end

  describe 'GET /inventories/:id' do
    it 'returns success' do
      inventory = create(:inventory)
      get inventory_path(inventory)
      expect(response).to have_http_status(:ok)
    end
  end

  context 'when not authenticated' do
    before { sign_out user }

    {
      'GET /inventories' => -> { get inventories_path },
      'GET /inventories/:id' => -> { get inventory_path(create(:inventory)) }
    }.each do |action, request|
      it "redirects #{action} to sign in" do
        instance_exec(&request)
        expect(response).to redirect_to(new_user_session_path)
      end
    end
  end
end
