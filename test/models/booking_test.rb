require "test_helper"

class BookingTest < ActiveSupport::TestCase
  setup do
    @user, @business, @staff, @service = create_owner
    @at = Time.zone.parse("#{Date.current + 1} 10:00")
  end

  test "times and price are calculated from the service" do
    @service.update!(buffer_minutes: 10)
    booking = create_booking(@business, @staff, @service, starts_at: @at)
    assert_equal @at + 30.minutes, booking.ends_at
    assert_equal @at + 40.minutes, booking.blocked_until
    assert_equal 2500, booking.price_cents
  end

  test "the DATABASE refuses overlapping bookings even if Ruby validations are skipped" do
    first = create_booking(@business, @staff, @service, starts_at: @at)
    clash = first.dup
    clash.manage_token = SecureRandom.alphanumeric(32)
    clash.starts_at = @at + 15.minutes
    clash.ends_at = @at + 45.minutes
    clash.blocked_until = @at + 45.minutes

    assert_raises(ActiveRecord::ExclusionViolation) { clash.save!(validate: false) }
  end

  test "cancelled bookings free the slot" do
    first = create_booking(@business, @staff, @service, starts_at: @at)
    first.update!(status: :cancelled)
    assert create_booking(@business, @staff, @service, starts_at: @at, email: "x@example.com").persisted?
  end

  test "availability hides taken slots" do
    create_booking(@business, @staff, @service, starts_at: @at)
    slots = Availability.new(@business, @service, @at.to_date).slots
    ten = slots.find { |s| s[:starts_at] == @at }
    refute ten[:available]
    assert slots.find { |s| s[:starts_at] == @at + 30.minutes }[:available]
  end
end
