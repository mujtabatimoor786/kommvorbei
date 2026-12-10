class SessionsController < ApplicationController
  allow_unauthenticated_access only: %i[new create]
  # #12 second layer of rate limiting (Rack::Attack is the first)
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> {
    SecurityEvent.record(:rate_limited, request: request, rule: "sessions#create")
    redirect_to new_session_path, alert: "Zu viele Versuche. Bitte warte ein paar Minuten."
  }

  def new
    redirect_to dashboard_root_path if authenticated?
  end

  def create
    user = User.active.authenticate_by(email_address: params[:email_address].to_s, password: params[:password].to_s)
    if user
      start_new_session_for user
      SecurityEvent.record(:login_succeeded, request: request, user: user)
      redirect_to after_authentication_url
    else
      # Same message whether the email exists or not (no account enumeration)
      SecurityEvent.record(:login_failed, request: request, email_hash: Digest::SHA256.hexdigest(params[:email_address].to_s.downcase)[0, 16])
      redirect_to new_session_path, alert: "E-Mail oder Passwort stimmt nicht."
    end
  end

  def destroy
    SecurityEvent.record(:logout, request: request, user: Current.user)
    terminate_session
    redirect_to new_session_path, status: :see_other
  end
end
