# Works out the bookable start times for one service on one day.
#
#   Availability.new(business, service, Date.new(2026, 12, 16)).slots
#   # => [{ starts_at: Tue, 16 Dec 2026 09:00 CET, available: true, staff_member: #<StaffMember> }, ...]
class Availability
  STEP = 15.minutes

  def initialize(business, service, date, now: Time.current)
    @business = business
    @service  = service
    @date     = date
    @now      = now
    @zone     = ActiveSupport::TimeZone[business.time_zone]
  end

  def slots
    return [] unless bookable_day?

    staff_members.flat_map { |staff| slots_for(staff) }
                 .group_by { |s| s[:starts_at] }
                 .map { |starts_at, options| options.find { |o| o[:available] } || options.first }
                 .sort_by { |s| s[:starts_at] }
  end

  def available_slot(starts_at)
    slots.find { |s| s[:available] && s[:starts_at] == starts_at }
  end

  private
    attr_reader :business, :service, :date, :now, :zone

    def bookable_day?
      day_start = zone.local(date.year, date.month, date.day)
      day_start.end_of_day >= now && day_start <= now + business.max_advance_days.days
    end

    def staff_members
      offering = business.staff_members.active.joins(:staff_services).where(staff_services: { service_id: service.id }).distinct
      offering.any? ? offering : business.staff_members.active
    end

    def slots_for(staff)
      length   = (service.duration_minutes + service.buffer_minutes).minutes
      earliest = now + business.min_notice_minutes.minutes
      busy     = busy_ranges(staff)

      staff.working_hours.select { |wh| wh.weekday == date.wday }.flat_map do |wh|
        block_start = at(wh.start_time)
        block_end   = at(wh.end_time)
        times = []
        t = block_start
        while t + length <= block_end
          range = t...(t + length)
          free = t >= earliest && busy.none? { |b| b.overlap?(range) }
          times << { starts_at: t, available: free, staff_member: staff }
          t += STEP
        end
        times
      end
    end

    def busy_ranges(staff)
      from = zone.local(date.year, date.month, date.day)
      to   = from + 1.day
      bookings = Booking.active.where(staff_member_id: staff.id).where("starts_at < ? AND blocked_until > ?", to, from)
      offs = business.time_offs.where(staff_member_id: [ nil, staff.id ]).overlapping(from, to)
      bookings.map { |b| b.starts_at...b.blocked_until } + offs.map { |o| o.starts_at...o.ends_at }
    end

    def at(time_of_day)
      zone.local(date.year, date.month, date.day, time_of_day.hour, time_of_day.min)
    end
end
