class ProcessedWebhookEvent < ApplicationRecord
  validates :provider, :event_id, presence: true
end
