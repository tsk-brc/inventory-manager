class ApplicationController < ActionController::Base
  before_action :authenticate_user!

  allow_browser versions: :modern
  stale_when_importmap_changes

  private

  def send_csv(name)
    send_data render_to_string, filename: "#{name}_#{Date.current.strftime('%Y%m%d')}.csv",
                                type: 'text/csv; charset=utf-8'
  end
end
