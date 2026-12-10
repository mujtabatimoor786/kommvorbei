class WorkingHour < ApplicationRecord
  belongs_to :staff_member

  validates :weekday, inclusion: { in: 0..6 }
  validates :start_time, :end_time, presence: true
  validate :start_before_end

  private
    def start_before_end
      return if start_time.blank? || end_time.blank?
      errors.add(:end_time, "muss nach der Startzeit liegen") if start_time.seconds_since_midnight >= end_time.seconds_since_midnight
    end
end
