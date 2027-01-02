require 'io/console'

namespace :users do
  desc 'Create an admin user, or make an existing user an admin'
  task create_admin: :environment do
    print 'メールアドレス: '
    email = $stdin.gets.to_s.chomp
    user = User.find_for_authentication(email: email) || User.new(email: email)

    # 引数や環境変数で受け取ると、シェルの履歴にパスワードが残る
    if user.new_record?
      user.password = $stdin.getpass('パスワード: ').to_s
      user.password_confirmation = $stdin.getpass('パスワード（確認用）: ').to_s
    end

    user.admin = true
    abort user.errors.full_messages.join("\n") unless user.save

    puts "#{user.email}を管理者にしました。"
  end
end
