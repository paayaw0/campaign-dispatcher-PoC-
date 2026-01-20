# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Campaign dashboard", type: :system, js: true do
  include ActionView::RecordIdentifier

  around do |example|
    original_adapter = ActiveJob::Base.queue_adapter
    ActiveJob::Base.queue_adapter = :test
    clear_enqueued_jobs
    clear_performed_jobs
    example.run
  ensure
    clear_enqueued_jobs
    clear_performed_jobs
    ActiveJob::Base.queue_adapter = original_adapter
  end

  let!(:campaign) do
    Campaign.create!(
      title: "Realtime Blast",
      recipients_input: "Jane Doe, jane@example.com\nJohn Smith, +15555552345"
    )
  end

  before do
    allow_any_instance_of(DispatchCampaignJob).to receive(:sleep)
    clear_enqueued_jobs
    clear_performed_jobs
  end

  def drain_enqueued_jobs
    until enqueued_jobs.empty?
      perform_enqueued_jobs
    end
  end

  it "streams live progress when a campaign is launched" do
    visit root_path

    within("##{dom_id(campaign)}", wait: 5) do
      expect(page).to have_selector(".badge", text: "Queued", count: 2)
    end

    within("##{dom_id(campaign)}") do
      accept_confirm do
        click_button "Launch now"
      end
    end

    within("##{dom_id(campaign)}") do
      expect(page).to have_selector(".badge", text: "Processing", wait: 5)
    end

    drain_enqueued_jobs

    within("##{dom_id(campaign)}") do
      expect(page).to have_selector(".badge", text: "Sent", count: 2, wait: 5)
      expect(page).to have_content("Completed")
    end
  end
end
