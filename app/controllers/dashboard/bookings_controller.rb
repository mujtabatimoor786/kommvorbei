module Dashboard
  class BookingsController < BaseController
    ALLOWED_STATUS_CHANGES = %w[completed no_show cancelled].freeze

    def new
      @booking = @business.bookings.new(starts_at: (Time.current + 1.hour).beginning_of_hour)
      @services = @business.services.bookable
    end

    # Manual booking (phone call / walk-in). Same overlap rules as online.
    def create
      @services = @business.services.bookable
      service = @services.find(params.dig(:booking, :service_id))
      starts_at = zone.parse(params.dig(:booking, :starts_at).to_s)
      customer = @business.customers.find_or_initialize_by(email: params.dig(:booking, :customer_email).to_s.strip.downcase)
      customer.name = params.dig(:booking, :customer_name).to_s.strip

      @booking = @business.bookings.new(service: service, starts_at: starts_at, customer: customer,
                                        staff_member: @business.staff_members.active.first,
                                        status: :confirmed, source: :manual)
      ActiveRecord::Base.transaction do
        customer.save!
        @booking.save!
      end
      redirect_to dashboard_root_path(date: starts_at.to_date.iso8601, booking_id: @booking.id), notice: "Termin eingetragen."
    rescue ActiveRecord::RecordInvalid, ActiveRecord::ExclusionViolation, ArgumentError
      @booking ||= @business.bookings.new
      @booking.errors.add(:base, "Der Termin konnte nicht gespeichert werden – ist die Zeit schon belegt?") if @booking.errors.empty?
      customer&.errors&.full_messages&.each { |m| @booking.errors.add(:base, m) }
      render :new, status: :unprocessable_content
    end

    def update
      booking = @business.bookings.find(params[:id]) # scoped: no IDOR
      status = params.dig(:booking, :status).to_s
      return head(:unprocessable_content) unless ALLOWED_STATUS_CHANGES.include?(status)

      Booking.transaction do
        booking.update!(status: status, cancelled_at: (Time.current if status == "cancelled"))
        booking.customer.increment!(:no_show_count) if status == "no_show"
      end
      redirect_to dashboard_root_path(date: booking.starts_at.in_time_zone(zone).to_date.iso8601, booking_id: booking.id), notice: "Gespeichert."
    end
  end
end
