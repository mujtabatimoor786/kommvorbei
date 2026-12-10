# The secret link in the confirmation email: view or cancel a booking
# without an account. The token is 32 random characters (unguessable).
class ManageBookingsController < ApplicationController
  allow_unauthenticated_access
  layout "public"
  before_action :set_booking

  rate_limit to: 30, within: 10.minutes, with: -> { head :too_many_requests }

  def show
    @business = @booking.business
  end

  def destroy
    if @booking.cancellable_by_customer?
      @booking.update!(status: :cancelled, cancelled_at: Time.current)
      redirect_to manage_booking_path(@booking.manage_token), notice: "Dein Termin wurde abgesagt."
    else
      redirect_to manage_booking_path(@booking.manage_token), alert: "Dieser Termin kann online nicht mehr abgesagt werden. Bitte ruf kurz an."
    end
  end

  private
    def set_booking
      token = params[:token].to_s
      raise ActiveRecord::RecordNotFound unless token.match?(/\A[A-Za-z0-9]{32}\z/)
      @booking = Booking.includes(:business, :service).find_by!(manage_token: token)
    end
end
