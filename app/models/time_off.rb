class TimeOff < ApplicationRecord
  belongs_to :business
  belongs_to :staff_member, optional: true

  validates :starts_at, :ends_at, presence: true
  validates :reason, length: { maximum: 200 }
  validate :starts_before_ends

  scope :overlapping, ->(from, to) { where("starts_at < ? AND ends_at > ?", to, from) }

  private
    def starts_before_ends
      return if starts_at.blank? || ends_at.blank?
      errors.add(:ends_at, "muss nach dem Beginn liegen") if starts_at >= ends_at
    end
end
