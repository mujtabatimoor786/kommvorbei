module Public
  # Customer booking flow: pick a time, enter details, book.
  class BookingsController < BaseController
    before_action :set_business
    before_action :set_service

    rate_limit to: 10, within: 10.minutes, only: :create, with: -> {
      SecurityEvent.record(:rate_limited, request: request, rule: "public/bookings#create")
      redirect_to public_business_path(@business || params[:slug]), alert: "Zu viele Buchungen in kurzer Zeit. Bitte versuche es später."
    }

    def new
      @date  = parse_date(params[:date]) || Date.current
      @days  = (0...14).map { |i| Date.current + i }
      @slots = Availability.new(@business, @service, @date).slots
      @booking_form = BookingForm.new
    end

    def create
      @booking_form = BookingForm.new(booking_form_params)
      flag_tampering!

      starts_at = Time.find_zone(@business.time_zone).iso8601(@booking_form.starts_at.to_s) rescue nil
      slot = starts_at && Availability.new(@business, @service, starts_at.to_date).available_slot(starts_at)

      unless @booking_form.valid? && slot
        @booking_form.errors.add(:starts_at, "ist nicht mehr verfügbar. Bitte wähle eine andere Zeit.") unless slot
        return rerender_with(starts_at&.to_date)
      end

      booking = nil
      ActiveRecord::Base.transaction do
        customer = @business.customers.find_or_initialize_by(email: @booking_form.email)
        customer.update!(name: @booking_form.name, phone: @booking_form.phone.presence || customer.phone)
        customer.consents.create!(kind: "privacy_policy", policy_version: Consent::PRIVACY_POLICY_VERSION, given_at: Time.current)
        booking = @business.bookings.create!(
          service: @service, staff_member: slot[:staff_member], customer: customer,
          starts_at: starts_at, status: :confirmed, source: :online,
          customer_note: @booking_form.customer_note
        )
      end

      BookingMailer.confirmation(booking).deliver_later
      redirect_to manage_booking_path(booking.manage_token), notice: "Du bist gebucht!"
    rescue ActiveRecord::ExclusionViolation, ActiveRecord::RecordInvalid
      # Someone else took the slot a split second earlier (DB constraint won).
      @booking_form.errors.add(:starts_at, "wurde gerade von jemand anderem gebucht. Bitte wähle eine andere Zeit.")
      rerender_with(starts_at&.to_date)
    end

    private
      def set_service
        @service = @business.services.bookable.find(params[:service_id])
      end

      # #6 Only these fields are accepted. Note: no price, no staff, no status.
      def booking_form_params
        params.require(:booking_form).permit(:starts_at, :name, :email, :phone, :customer_note, :privacy_consent)
      end

      # #19 Someone tried to send their own price → log it (it's ignored anyway).
      def flag_tampering!
        suspicious = params.fetch(:booking_form, {}).keys & %w[price price_cents amount currency status staff_member_id]
        SecurityEvent.record(:booking_price_tampering, request: request, fields: suspicious, business_id: @business.id) if suspicious.any?
      end

      def rerender_with(date)
        @date  = date || Date.current
        @days  = (0...14).map { |i| Date.current + i }
        @slots = Availability.new(@business, @service, @date).slots
        render :new, status: :unprocessable_content
      end

      def parse_date(value)
        Date.iso8601(value.to_s)
      rescue Date::Error
        nil
      end
  end
end
