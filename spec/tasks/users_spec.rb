require 'rails_helper'
require 'rake'

RSpec.describe 'users:create_admin', type: :task do
  before do
    Rails.application.load_tasks unless Rake::Task.task_defined?('users:create_admin')
    Rake::Task['users:create_admin'].reenable
  end

  def create_admin(email, passwords = [nil])
    allow($stdin).to receive(:gets).and_return("#{email}\n")
    allow($stdin).to receive(:getpass).and_return(*passwords)
    Rake::Task['users:create_admin'].invoke
  end

  it 'creates an admin' do
    expect { create_admin('boss@example.com', %w[password123 password123]) }
      .to output(/boss@example.comを管理者にしました。/).to_stdout

    user = User.find_by!(email: 'boss@example.com')
    expect(user).to be_admin
    expect(user).to be_valid_password('password123')
  end

  it 'makes an existing user an admin without asking for a password' do
    user = create(:user)

    expect { create_admin(user.email.upcase) }.to output.to_stdout
    expect($stdin).not_to have_received(:getpass)
    expect(user.reload).to be_admin
    expect(user).to be_valid_password('password123')
  end

  it 'creates nothing when the passwords do not match' do
    expect { create_admin('boss@example.com', %w[password123 password124]) }
      .to raise_error(SystemExit).and output.to_stdout.and output(/パスワード/).to_stderr
    expect(User.find_by(email: 'boss@example.com')).to be_nil
  end
end
