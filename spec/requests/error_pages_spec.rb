require 'rails_helper'

RSpec.describe 'Error pages' do
  let(:heading) { response.parsed_body.at_css('main h1')&.text }

  def nav_links
    response.parsed_body.at_css('nav').css('a').map { |link| [link.text.strip, link['href']] }
  end

  describe 'a record that does not exist' do
    context 'when signed in' do
      before { sign_in create(:user) }

      %w[/products/0 /products/0/edit /warehouses/0 /inventories/0 /stock_movements/0 /inventories/0.csv].each do |path|
        it "shows the 404 page inside the app for #{path}" do
          get path

          expect(response).to have_http_status(:not_found)
          expect(response.media_type).to eq('text/html')
          expect(heading).to eq('ページが見つかりません')
          expect(nav_links).to include(['商品', products_path])
        end
      end

      it 'shows the 404 page when updating or deleting it' do
        patch '/products/0', params: { product: { name: 'x' } }
        expect(response).to have_http_status(:not_found)

        delete '/products/0'
        expect(response).to have_http_status(:not_found)
        expect(heading).to eq('ページが見つかりません')
      end
    end

    it 'asks to sign in first' do
      get '/products/0'
      expect(response).to redirect_to(new_user_session_path)
    end
  end

  # テスト環境では、publicのページの代わりに開発者向けのエラー画面や例外そのものが返る
  describe 'static pages used in production' do
    before do
      allow(Rails.application).to receive(:env_config).and_return(
        Rails.application.env_config.merge('action_dispatch.show_exceptions' => :all,
                                           'action_dispatch.show_detailed_exceptions' => false)
      )
      sign_in create(:user)
    end

    it 'shows the 404 page for an unknown URL' do
      get '/no-such-page'

      expect(response).to have_http_status(:not_found)
      expect(heading).to eq('ページが見つかりません')
    end

    it 'shows the 500 page without the details of the error' do
      allow(Product).to receive(:search).and_raise('secret detail')
      get products_path

      expect(response).to have_http_status(:internal_server_error)
      expect(heading).to eq('エラーが発生しました')
      expect(response.body).not_to include('secret detail')
    end

    it 'has the same navigation links as the app' do
      get products_path
      app_links = nav_links

      %w[/404.html /500.html].each do |path|
        get path
        expect(nav_links).to eq(app_links)
      end
    end
  end
end
