# #6 Server-side validation of the public booking form.
class BookingForm
  include ActiveModel::Model
  include ActiveModel::Attributes

  attribute :starts_at, :string
  attribute :name, :string
  attribute :email, :string
  attribute :phone, :string
  attribute :customer_note, :string
  attribute :privacy_consent, :boolean, default: false

  validates :starts_at, presence: { message: "– bitte wähle eine Uhrzeit" }
  validates :name, presence: true, length: { maximum: 120 }
  validates :email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP }, length: { maximum: 254 }
  validates :phone, format: { with: /\A[+0-9 ()\/-]{6,25}\z/, message: "ist keine gültige Telefonnummer" }, allow_blank: true
  validates :customer_note, length: { maximum: 500 }
  validates :privacy_consent, acceptance: { accept: true, message: "– bitte stimme der Datenverarbeitung zu" }

  def email=(value)
    super(value.to_s.strip.downcase)
  end

  def name=(value)
    super(value.to_s.strip)
  end

  def self.human_attribute_name(attr, options = {})
    { starts_at: "Uhrzeit", name: "Name", email: "E-Mail", phone: "Telefon", customer_note: "Notiz", privacy_consent: "Einwilligung" }.fetch(attr.to_sym) { super }
  end
end
