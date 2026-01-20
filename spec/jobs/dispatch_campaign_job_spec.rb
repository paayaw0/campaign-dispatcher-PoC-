# frozen_string_literal: true

require "rails_helper"

RSpec.describe DispatchCampaignJob, type: :job do
  let(:campaign) { Campaign.create!(title: "Spring Launch", recipients_input: "Jane <jane@example.com>") }
  let!(:queued_recipient) { campaign.recipients.first }
  let!(:already_sent_recipient) { campaign.recipients.create!(name: "Will", email: "will@example.com", status: :sent) }

  before do
    allow_any_instance_of(described_class).to receive(:sleep)
  end

  describe "#perform" do
    it "marks queued recipients as sent and completes the campaign" do
      described_class.perform_now(campaign.id)

      expect(queued_recipient.reload).to be_status_sent
      expect(already_sent_recipient.reload).to be_status_sent
      expect(campaign.reload).to be_status_completed
    end

    it "marks a recipient as failed when delivery raises" do
      doomed = campaign.recipients.create!(name: "Doomed", email: "doom@example.com")

      allow_any_instance_of(Recipient).to receive(:status_sent!).and_wrap_original do |original, *args|
        recipient = original.receiver
        raise StandardError, "SMTP down" if recipient == doomed

        original.call(*args)
      end

      described_class.perform_now(campaign.id)

      expect(doomed.reload).to be_status_failed
      expect(campaign.reload).to be_status_completed
    end
  end
end
