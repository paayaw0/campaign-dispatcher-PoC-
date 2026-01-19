# frozen_string_literal: true

class Recipient < ApplicationRecord
  belongs_to :campaign

  enum :status, { queued: 0, sent: 1, failed: 2 }, prefix: true

  validates :name, presence: true
  validate :contact_method_present

  after_create_commit -> { broadcast_append_later_to recipients_stream, target: recipients_target, partial: "campaigns/recipient", locals: { recipient: self } }
  after_update_commit -> { broadcast_replace_later_to recipients_stream, partial: "campaigns/recipient", locals: { recipient: self } }
  after_destroy_commit -> { broadcast_remove_to recipients_stream, target: ActionView::RecordIdentifier.dom_id(self) }
  after_commit :refresh_campaign_card

  private

  def recipients_stream
    [ "campaign", campaign_id, "recipients" ]
  end

  def recipients_target
    ActionView::RecordIdentifier.dom_id(campaign, :recipients)
  end

  def contact_method_present
    return if email.present? || phone_number.present?

    errors.add(:base, "Email or phone number must be present")
  end

  def refresh_campaign_card
    campaign.broadcast_replace_later_to "campaigns", partial: "campaigns/campaign", locals: { campaign: campaign }
  end
end
