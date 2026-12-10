class Booking < ApplicationRecord
  belongs_to :business
  belongs_to :service
  belongs_to :staff_member
  belongs_to :customer

  enum :status, { pending: 0, confirmed: 1, cancelled: 2, completed: 3, no_show: 4 }
  enum :source, { online: 0, manual: 1 }

  has_secure_token :manage_token, length: 32

  # #19 The price is ALWAYS copied from the service on the server.
  # Whatever price a browser sends is ignored (it's not even a permitted param).
  before_validation :copy_price_and_times_from_service, on: :create

  validates :starts_at, presence: true
  validates :customer_note, length: { maximum: 500 }
  validate  :service_belongs_to_business
  validate  :staff_belongs_to_business
  validate  :no_overlap, on: :create

  scope :active, -> { where(status: [ :pending, :confirmed ]) }
  scope :on_day, ->(date, zone) {
    from = date.in_time_zone(zone).beginning_of_day
    where(starts_at: from...(from + 1.day))
  }

  def cancellable_by_customer?
    active? && starts_at > business.cancellation_deadline_hours.hours.from_now
  end

  def active? = pending? || confirmed?

  def price_label
    ActiveSupport::NumberHelper.number_to_currency(price_cents / 100.0, unit: "€", format: "%n %u", separator: ",", delimiter: ".")
  end

  private
    def copy_price_and_times_from_service
      return if service.nil? || starts_at.nil?

      self.price_cents   = service.price_cents
      self.currency      = service.currency
      self.ends_at       = starts_at + service.duration_minutes.minutes
      self.blocked_until = ends_at + service.buffer_minutes.minutes
    end

    def service_belongs_to_business
      errors.add(:service, "gehört nicht zu diesem Laden") if service && service.business_id != business_id
    end

    def staff_belongs_to_business
      errors.add(:staff_member, "gehört nicht zu diesem Laden") if staff_member && staff_member.business_id != business_id
    end

    # Friendly check for the form. The real guarantee is the database
    # exclusion constraint "bookings_no_overlap" (handles race conditions).
    def no_overlap
      return if staff_member.nil? || starts_at.nil? || blocked_until.nil?

      clash = Booking.active.where(staff_member_id: staff_member_id)
                     .where("starts_at < ? AND blocked_until > ?", blocked_until, starts_at)
      errors.add(:starts_at, "ist leider gerade vergeben") if clash.exists?
    end
end
