# Sign-up for business owners: creates the user, their business, the owner as
# first staff member and default opening hours (Mon–Fri 09:00–18:00).
class RegistrationsController < ApplicationController
  allow_unauthenticated_access
  rate_limit to: 5, within: 1.hour, only: :create, with: -> {
    SecurityEvent.record(:rate_limited, request: request, rule: "registrations#create")
    redirect_to signup_path, alert: "Zu viele Versuche. Bitte versuche es später noch einmal."
  }

  def new
    @user = User.new
    @business = Business.new
  end

  def create
    @user = User.new(user_params)
    @business = Business.new(business_params.merge(owner: @user))

    unless params[:accept_terms] == "1"
      @user.errors.add(:base, "Bitte akzeptiere AGB und Datenschutzerklärung.")
      return render :new, status: :unprocessable_content
    end

    saved = ActiveRecord::Base.transaction do
      @user.save && @business.save && setup_defaults! || raise(ActiveRecord::Rollback)
    end

    if saved
      start_new_session_for @user
      SecurityEvent.record(:signup, request: request, user: @user)
      redirect_to dashboard_root_path, notice: "Willkommen bei Kommvorbei! Trag jetzt deine erste Leistung ein."
    else
      render :new, status: :unprocessable_content
    end
  end

  private
    # #6 + mass-assignment protection: only these fields can be set.
    # platform_admin, status, owner_id etc. can never come from a form.
    def user_params = params.require(:user).permit(:first_name, :last_name, :email_address, :password, :password_confirmation)
    def business_params = params.require(:business).permit(:name, :slug, :category, :city)

    def setup_defaults!
      staff = @business.staff_members.create!(display_name: @user.first_name.presence || @business.name, role: :owner, user: @user)
      (1..5).each { |day| staff.working_hours.create!(weekday: day, start_time: "09:00", end_time: "18:00") }
      true
    end
end
