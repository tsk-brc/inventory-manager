class ApplicationController < ActionController::Base
  rescue_from ActiveRecord::RecordNotFound, with: :render_not_found

  before_action :authenticate_user!

  allow_browser versions: :modern
  stale_when_importmap_changes

  private

  # CSVなどHTML以外の形式で開かれても、404の画面はHTMLしか用意していない
  def render_not_found
    render 'application/not_found', formats: :html, status: :not_found
  end

  def send_csv(name)
    send_data render_to_string, filename: "#{name}_#{Date.current.strftime('%Y%m%d')}.csv",
                                type: 'text/csv; charset=utf-8'
  end
end
