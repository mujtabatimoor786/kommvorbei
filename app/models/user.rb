class User < ApplicationRecord
  # #5  bcrypt hashing via has_secure_password – only password_digest is stored.
  # #17 Password reset tokens are signed and expire after 15 minutes. They are
  #     also tied to the current password digest, so a used link stops working.
  has_secure_password reset_token: { expires_in: 15.minutes }

  has_many :sessions, dependent: :destroy
  has_many :businesses, foreign_key: :owner_id, inverse_of: :owner, dependent: :restrict_with_error

  normalizes :email_address, with: ->(e) { e.strip.downcase }

  # #6 Server-side validation (the browser's checks can be bypassed)
  validates :email_address, presence: true, uniqueness: { case_sensitive: false },
                            format: { with: URI::MailTo::EMAIL_REGEXP }, length: { maximum: 254 }
  # bcrypt only uses the first 72 bytes – reject longer so nothing is silently cut off.
  validates :password, length: { minimum: 12, maximum: 72 }, allow_nil: true
  validates :first_name, :last_name, length: { maximum: 80 }
  validates :locale, inclusion: { in: %w[de en] }

  scope :active, -> { where(deleted_at: nil) }

  def admin? = platform_admin?
end
