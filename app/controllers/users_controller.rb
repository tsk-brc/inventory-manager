class UsersController < ApplicationController
  before_action :require_admin

  def index
    @users = User.order(:email).page(params[:page])
  end

  def new
    @user = User.new
  end

  def create
    @user = User.new(user_params)

    if @user.save
      redirect_to users_path, notice: t('.success')
    else
      render :new, status: :unprocessable_content
    end
  end

  private

  # 管理者用の画面があることを知らせないよう、権限のエラーではなく404を返す
  def require_admin
    render_not_found unless current_user.admin?
  end

  def user_params
    params.expect(user: %i[email password password_confirmation])
  end
end
