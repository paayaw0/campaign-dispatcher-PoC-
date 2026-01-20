# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Campaigns", type: :request do
  describe "POST /campaigns" do
    let(:valid_params) do
      {
        campaign: {
          title: "Holiday Promo",
          recipients_input: "Jane Doe, jane@example.com\n+15555551212"
        }
      }
    end

    it "creates a campaign with the supplied recipients" do
      expect do
        post campaigns_path, params: valid_params
      end.to change(Campaign, :count).by(1).and change(Recipient, :count).by(2)

      expect(response).to redirect_to(campaigns_path)
      follow_redirect!
      expect(response.body).to include("Campaign created successfully.")
    end

    it "returns errors when no recipients can be parsed" do
      expect do
        post campaigns_path, params: { campaign: { title: "No Contacts", recipients_input: "" } }
      end.not_to change(Campaign, :count)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("Add at least one recipient")
    end

    it "rejects recipient lines without contact information" do
      expect do
        post campaigns_path, params: { campaign: { title: "Bad Line", recipients_input: "Only Name" } }
      end.not_to change(Campaign, :count)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("Missing contact info for &#39;Only Name&#39;")
    end
  end
end
