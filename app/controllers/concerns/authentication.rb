# #1 Authentication (Rails 8 built-in, server-side sessions).
module Authentication
  extend ActiveSupport::Concern

  SESSION_LIFETIME = 14.days

  included do
    before_action :require_authentication
    helper_method :authenticated?
  end

  class_methods do
    def allow_unauthenticated_access(**options)
      skip_before_action :require_authentication, **options
    end
  end

  private
    def authenticated?
      resume_session
    end

    def require_authentication
      resume_session || request_authentication
    end

    def resume_session
      Current.session ||= find_session_by_cookie
    end

    # Sessions older than SESSION_LIFETIME are refused and deleted, so a
    # stolen cookie doesn't work forever. Deleted users can't log back in.
    def find_session_by_cookie
      return unless (id = cookies.signed[:session_id])

      session_record = Session.includes(:user).find_by(id: id)
      return unless session_record

      if session_record.created_at < SESSION_LIFETIME.ago || session_record.user.deleted_at.present?
        session_record.destroy
        cookies.delete(:session_id)
        return
      end
      session_record
    end

    def request_authentication
      session[:return_to_after_authenticating] = request.url if request.get? || request.head?
      redirect_to new_session_path
    end

    def after_authentication_url
      url = session.delete(:return_to_after_authenticating)
      # only ever redirect back to our own site (no open redirects)
      url.present? && URI.parse(url).host == request.host ? url : dashboard_root_url
    rescue URI::InvalidURIError
      dashboard_root_url
    end

    def start_new_session_for(user)
      reset_session # #15 new session id on login (prevents session fixation)
      user.sessions.create!(user_agent: request.user_agent.to_s.first(255), ip_address: request.remote_ip).tap do |session|
        Current.session = session
        # #15 httponly + secure + same_site; signed so it can't be forged
        cookies.signed[:session_id] = {
          value: session.id, httponly: true, secure: Rails.env.production?,
          same_site: :lax, expires: SESSION_LIFETIME.from_now
        }
      end
    end

    def terminate_session
      Current.session&.destroy
      cookies.delete(:session_id)
      reset_session
    end
end
