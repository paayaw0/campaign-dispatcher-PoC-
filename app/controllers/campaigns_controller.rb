# frozen_string_literal: true

class CampaignsController < ApplicationController
  before_action :load_campaigns, only: :index
  before_action :set_campaign, only: %i[show launch]

  def index
    @campaign = Campaign.new
  end

  def show; end

  def create
    @campaign = Campaign.new(campaign_params)

    if @campaign.save
      respond_to do |format|
        format.html { redirect_to campaigns_path, notice: "Campaign created successfully." }
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace(
            "campaign_form",
            partial: "campaigns/form",
            locals: { campaign: Campaign.new }
          )
        end
      end
    else
      @campaigns = Campaign.includes(:recipients).order(created_at: :desc)

      respond_to do |format|
        format.html { render :index, status: :unprocessable_entity }
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace(
            "campaign_form",
            partial: "campaigns/form",
            locals: { campaign: @campaign }
          ), status: :unprocessable_entity
        end
      end
    end
  end

  def launch
    if @campaign.status_completed?
      respond_to do |format|
        format.html { redirect_to campaigns_path, alert: "Campaign already completed." }
        format.turbo_stream { head :ok }
      end
      return
    end

    @campaign.status_processing! unless @campaign.status_processing?
    DispatchCampaignJob.perform_later(@campaign.id)

    respond_to do |format|
      format.html { redirect_to campaigns_path, notice: "Campaign launch started." }
      format.turbo_stream
    end
  end

  private

  def load_campaigns
    @campaigns = Campaign.includes(:recipients).order(created_at: :desc)
  end

  def set_campaign
    @campaign = Campaign.includes(:recipients).find(params[:id])
  end

  def campaign_params
    params.require(:campaign).permit(:title, :recipients_input)
  end
end
