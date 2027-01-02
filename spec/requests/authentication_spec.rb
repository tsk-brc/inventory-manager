require 'rails_helper'

RSpec.describe 'Authentication' do
  let(:user) { create(:user) }
  let(:card) { response.parsed_body.at_css('.auth-card') }

  describe 'GET /users/sign_in' do
    it 'shows the form in a card with links to the other forms' do
      get new_user_session_path

      expect(card.css('input.form-control').pluck('id')).to eq(%w[user_email user_password])
      expect(card.at_css('input[type=submit]')['value']).to eq('ログイン')
      expect(card.css('a').pluck('href')).to eq([new_user_password_path])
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

  describe 'repeated sign-in failures' do
    include ActiveSupport::Testing::TimeHelpers

    def sign_in_with(password)
      post user_session_path, params: { user: { email: user.email, password: password } }
    end

    def fail_to_sign_in(times)
      times.times { sign_in_with('wrong-password') }
    end

    it 'rejects even the correct password after too many failures in a row' do
      fail_to_sign_in(User.maximum_attempts)
      sign_in_with(user.password)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include('ログインの失敗が続いたためアカウントをロックしました。')
      get root_path
      expect(response).to redirect_to(new_user_session_path)
    end

    it 'accepts the correct password again after a while' do
      fail_to_sign_in(User.maximum_attempts)

      travel(User.unlock_in + 1.minute) { sign_in_with(user.password) }
      expect(response).to redirect_to(root_path)
    end

    it 'starts counting again after a successful sign-in' do
      fail_to_sign_in(User.maximum_attempts - 1)
      sign_in_with(user.password)
      expect(response).to redirect_to(root_path)
      delete destroy_user_session_path

      fail_to_sign_in(1)
      sign_in_with(user.password)
      expect(response).to redirect_to(root_path)
    end
  end

  describe 'sign-up' do
    it 'has no page to sign up' do
      get '/users/sign_up'
      expect(response).to have_http_status(:not_found)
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
