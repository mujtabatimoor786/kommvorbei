class ApplicationController < ActionController::Base
  include Authentication
  allow_browser versions: :modern

  # #16 CSRF protection: every form carries a secret token; a request from
  # another website without it is rejected (and logged, #8).
  protect_from_forgery with: :exception

  stale_when_importmap_changes

  rescue_from ActionController::InvalidAuthenticityToken do
    SecurityEvent.record(:invalid_csrf_token, request: request, user: Current.user)
    head :unprocessable_content
  end

  rescue_from ActiveRecord::RecordNotFound do
    render file: Rails.public_path.join("404.html"), status: :not_found, layout: false
  end

  private
    def current_user = Current.user
    helper_method :current_user
end
