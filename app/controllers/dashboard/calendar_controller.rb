module Dashboard
  class CalendarController < BaseController
    def show
      @date = begin
        Date.iso8601(params[:date].to_s)
      rescue Date::Error
        Date.current
      end
      @bookings = @business.bookings.on_day(@date, @business.time_zone)
                           .includes(:service, :customer).order(:starts_at)
      @active_count = @bookings.count(&:active?)
      @next_booking = @business.bookings.active.where("starts_at > ?", Time.current).order(:starts_at).first
      @selected = @bookings.find { |b| b.id.to_s == params[:booking_id].to_s } || @bookings.first
    end
  end
end
