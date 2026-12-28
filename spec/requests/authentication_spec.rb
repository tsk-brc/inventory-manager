require 'rails_helper'

RSpec.describe 'Authentication' do
  let(:user) { create(:user) }
  let(:card) { response.parsed_body.at_css('.auth-card') }

  describe 'GET /users/sign_in' do
    it 'shows the form in a card with links to the other forms' do
      get new_user_session_path

      expect(card.css('input.form-control').pluck('id')).to eq(%w[user_email user_password])
      expect(card.at_css('input[type=submit]')['value']).to eq('ログイン')
      expect(card.css('a').pluck('href')).to eq([new_user_registration_path, new_user_password_path])
    end
  end

  describe 'POST /users/sign_in' do
    it 'signs in' do
      post user_session_path, params: { user: { email: user.email, password: user.password } }
      expect(response).to redirect_to(root_path)
    end

    it 'shows the form again on a wrong password' do
      post user_session_path, params: { user: { email: user.email, password: 'wrong-password' } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include('メールアドレスまたはパスワードが違います。')
      expect(card).to be_present
    end
  end

  describe 'POST /users' do
    it 'shows each error next to its field' do
      post user_registration_path, params: { user: { email: 'x', password: 'abc', password_confirmation: 'abd' } }

      expect(card).to be_present
      expect(field_error('user_email')).to eq('メールアドレスは不正な値です')
      expect(field_error('user_password')).to eq('パスワードは6文字以上で入力してください')
      expect(field_error('user_password_confirmation')).to be_present
    end
  end

  describe 'password reset' do
    it 'shows the error next to the email field for an unknown address' do
      post user_password_path, params: { user: { email: 'unknown@example.com' } }

      expect(card).to be_present
      expect(field_error('user_email')).to be_present
    end

    it 'changes the password through the form' do
      token = user.send_reset_password_instructions
      get edit_user_password_path(reset_password_token: token)
      form_token = card.at_css('input[name="user[reset_password_token]"]')['value']

      patch user_password_path, params: { user: { reset_password_token: form_token, password: 'new-password',
                                                  password_confirmation: 'new-password' } }
      expect(user.reload).to be_valid_password('new-password')
    end
  end
end
