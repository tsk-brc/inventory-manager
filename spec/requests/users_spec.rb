require 'rails_helper'

RSpec.describe 'Users' do
  let(:admin) { create(:user, :admin) }
  let(:new_user) { { email: 'new@example.com', password: 'password123', password_confirmation: 'password123' } }
  let(:nav_paths) { response.parsed_body.at_css('nav').css('a').pluck('href') }

  context 'when signed in as an admin' do
    before { sign_in admin }

    it 'lists users with their roles' do
      member = create(:user)
      get users_path

      expect(list_rows(1).zip(list_rows(2))).to include([admin.email, '管理者'], [member.email, '一般'])
      expect(nav_paths).to include(users_path)
    end

    it 'creates a user who can sign in' do
      get new_user_path
      expect(response).to have_http_status(:ok)

      expect { post users_path, params: { user: new_user } }.to change(User, :count).by(1)
      expect(response).to redirect_to(users_path)
      expect(flash[:notice]).to eq('ユーザーを登録しました。')

      sign_out admin
      post user_session_path, params: { user: new_user.slice(:email, :password) }
      expect(response).to redirect_to(root_path)
    end

    it 'stays signed in as the admin after creating a user' do
      post users_path, params: { user: new_user }
      follow_redirect!
      expect(response.parsed_body.at_css('nav').text).to include(admin.email)
    end

    it 'does not create an admin' do
      post users_path, params: { user: new_user.merge(admin: true) }
      expect(User.find_by!(email: new_user[:email])).not_to be_admin
    end

    it 'shows each error next to its field' do
      post users_path, params: { user: { email: 'x', password: 'abc', password_confirmation: 'abd' } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(field_error('user_email')).to eq('メールアドレスは不正な値です')
      expect(field_error('user_password')).to eq('パスワードは6文字以上で入力してください')
      expect(field_error('user_password_confirmation')).to be_present
    end
  end

  {
    'GET /users' => -> { get users_path },
    'GET /users/new' => -> { get new_user_path },
    'POST /users' => -> { post users_path, params: { user: new_user } }
  }.each do |action, request|
    it "hides #{action} from users who are not admins" do
      sign_in create(:user)

      expect { instance_exec(&request) }.not_to change(User, :count)
      expect(response).to have_http_status(:not_found)
      expect(nav_paths).not_to include(users_path)
    end

    it "redirects #{action} to sign in when not authenticated" do
      expect { instance_exec(&request) }.not_to change(User, :count)
      expect(response).to redirect_to(new_user_session_path)
    end
  end
end
