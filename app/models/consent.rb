class Consent < ApplicationRecord
  PRIVACY_POLICY_VERSION = "2026-12".freeze

  belongs_to :customer

  validates :kind, inclusion: { in: %w[privacy_policy] }
  validates :policy_version, :given_at, presence: true
end
