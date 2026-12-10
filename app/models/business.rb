class Business < ApplicationRecord
  CATEGORIES = %w[hairdresser physio driving_school beauty workshop pet_grooming other].freeze
  RESERVED_SLUGS = %w[admin api login logout session sessions passwords signup dashboard webhooks up assets rails].freeze
  LOGO_TYPES = %w[image/png image/jpeg image/webp].freeze
  LOGO_MAX_SIZE = 2.megabytes

  belongs_to :owner, class_name: "User"
  has_many :staff_members, dependent: :destroy
  has_many :services, -> { order(:position, :id) }, dependent: :destroy
  has_many :customers, dependent: :destroy
  has_many :bookings, dependent: :destroy
  has_many :time_offs, dependent: :destroy
  has_one_attached :logo

  enum :status, { active: 0, suspended: 1 }

  normalizes :slug, with: ->(s) { s.to_s.strip.downcase }

  # #6 server-side validation
  validates :name, presence: true, length: { maximum: 120 }
  validates :slug, presence: true, uniqueness: { case_sensitive: false }, length: { in: 3..60 },
                   format: { with: /\A[a-z0-9]+(?:-[a-z0-9]+)*\z/, message: "darf nur Kleinbuchstaben, Zahlen und Bindestriche enthalten" },
                   exclusion: { in: RESERVED_SLUGS }
  validates :category, inclusion: { in: CATEGORIES }
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_blank: true
  validates :time_zone, inclusion: { in: ActiveSupport::TimeZone.all.map { |z| z.tzinfo.name } }
  validates :min_notice_minutes, numericality: { only_integer: true, in: 0..10_080 }
  validates :max_advance_days, numericality: { only_integer: true, in: 1..365 }
  validates :cancellation_deadline_hours, numericality: { only_integer: true, in: 0..168 }
  validates :description, length: { maximum: 2_000 }
  validate :logo_is_safe_image

  def to_param = slug

  def owned_by?(user) = user.present? && owner_id == user.id

  private
    # #18 Only small PNG/JPEG/WebP files. The type is sniffed from the file's
    # bytes by Active Storage (Marcel), not taken from the filename/browser.
    def logo_is_safe_image
      return unless logo.attached?

      unless LOGO_TYPES.include?(logo.blob.content_type)
        errors.add(:logo, "muss ein PNG-, JPEG- oder WebP-Bild sein")
      end
      if logo.blob.byte_size > LOGO_MAX_SIZE
        errors.add(:logo, "darf höchstens 2 MB groß sein")
      end
    end
end
