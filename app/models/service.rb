class Service < ApplicationRecord
  belongs_to :business
  has_many :staff_services, dependent: :destroy
  has_many :staff_members, through: :staff_services
  has_many :bookings, dependent: :restrict_with_error

  validates :name, presence: true, length: { maximum: 120 }
  validates :duration_minutes, numericality: { only_integer: true, in: 5..480 }
  validate  :duration_in_five_minute_steps
  validates :buffer_minutes, numericality: { only_integer: true, in: 0..120 }
  validates :price_cents, numericality: { only_integer: true, in: 0..1_000_000 }
  validates :currency, inclusion: { in: %w[EUR] }
  validates :description, length: { maximum: 1_000 }

  scope :bookable, -> { where(active: true) }

  # Form helper: owners type euros ("48,50"), we store integer cents.
  def price_euros
    price_cents.to_i / 100.0
  end

  def price_euros=(value)
    normalized = value.to_s.strip.tr(",", ".")
    self.price_cents = normalized.match?(/\A\d{1,5}(\.\d{1,2})?\z/) ? (BigDecimal(normalized) * 100).to_i : -1
  end

  private
    def duration_in_five_minute_steps
      errors.add(:duration_minutes, "muss in 5-Minuten-Schritten sein") if duration_minutes.to_i % 5 != 0
    end
end
