# frozen_string_literal: true

class Recipient < ApplicationRecord
  belongs_to :campaign

  enum status: { queued: 0, sent: 1, failed: 2 }, _prefix: true

  validates :name, presence: true
  validate :contact_method_present

  private

  def contact_method_present
    return if email.present? || phone_number.present?

    errors.add(:base, "Email or phone number must be present")
  end
end
