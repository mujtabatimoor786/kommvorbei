class StaffMember < ApplicationRecord
  belongs_to :business
  belongs_to :user, optional: true
  has_many :working_hours, dependent: :destroy
  has_many :staff_services, dependent: :destroy
  has_many :services, through: :staff_services
  has_many :bookings, dependent: :restrict_with_error

  enum :role, { owner: 0, staff: 1 }

  validates :display_name, presence: true, length: { maximum: 80 }

  scope :active, -> { where(active: true) }
end
