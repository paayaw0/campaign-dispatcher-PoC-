# frozen_string_literal: true

class DispatchCampaignJob < ApplicationJob
  queue_as :default

  def perform(campaign_id)
    campaign = Campaign.find(campaign_id)

    campaign.status_processing! unless campaign.status_processing?

    campaign.recipients.find_each do |recipient|
      next unless recipient.status_queued?

      simulate_send(recipient)
    end

    campaign.status_completed!
  end

  private

  def simulate_send(recipient)
    sleep(rand(1..3))
    recipient.status_sent!
  rescue StandardError => e
    Rails.logger.error("Failed to dispatch recipient #{recipient.id}: #{e.message}")
    recipient.status_failed!
  end
end
