class StaffService < ApplicationRecord
  belongs_to :staff_member
  belongs_to :service
end
