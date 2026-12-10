class Customer < ApplicationRecord
  belongs_to :business
  belongs_to :user, optional: true
  has_many :bookings, dependent: :restrict_with_error
  has_many :consents, dependent: :destroy

  # #3 Personal data is encrypted at rest (Active Record Encryption).
  # Email is deterministic so we can still look a customer up by email.
  encrypts :email, deterministic: true, downcase: true
  encrypts :phone
  encrypts :notes

  validates :name, presence: true, length: { maximum: 120 }
  validates :email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP }, length: { maximum: 254 }
  validates :phone, format: { with: /\A[+0-9 ()\/-]{6,25}\z/, message: "ist keine gültige Telefonnummer" }, allow_blank: true
  validates :notes, length: { maximum: 2_000 }
end
