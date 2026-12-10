class PasswordsController < ApplicationController
  allow_unauthenticated_access
  before_action :set_user_by_token, only: %i[edit update]
  rate_limit to: 5, within: 15.minutes, only: :create, with: -> {
    SecurityEvent.record(:rate_limited, request: request, rule: "passwords#create")
    redirect_to new_password_path, alert: "Zu viele Versuche. Bitte warte ein paar Minuten."
  }

  def new
  end

  def create
    if (user = User.active.find_by(email_address: params[:email_address].to_s.strip.downcase))
      PasswordsMailer.reset(user).deliver_later
      SecurityEvent.record(:password_reset_requested, request: request, user: user)
    end
    # Same answer either way – nobody can test which emails have accounts.
    redirect_to new_session_path, notice: "Falls es ein Konto mit dieser E-Mail gibt, ist ein Link unterwegs. Er ist 15 Minuten gültig."
  end

  def edit
  end

  def update
    if @user.update(params.permit(:password, :password_confirmation))
      @user.sessions.destroy_all # log out everywhere after a reset
      SecurityEvent.record(:password_reset_completed, request: request, user: @user)
      redirect_to new_session_path, notice: "Dein Passwort wurde geändert. Bitte melde dich an."
    else
      flash.now[:alert] = @user.errors.full_messages.to_sentence
      render :edit, status: :unprocessable_content
    end
  end

  private
    # #17 The token is signed, expires after 15 minutes, and becomes invalid
    # as soon as the password changes (single use).
    def set_user_by_token
      @user = User.find_by_password_reset_token!(params[:token])
    rescue ActiveSupport::MessageVerifier::InvalidSignature, ActiveRecord::RecordNotFound
      SecurityEvent.record(:password_reset_invalid_token, request: request)
      redirect_to new_password_path, alert: "Der Link ist ungültig oder abgelaufen. Fordere einfach einen neuen an."
    end
end
