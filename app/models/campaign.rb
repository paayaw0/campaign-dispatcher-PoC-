# frozen_string_literal: true

class Campaign < ApplicationRecord
  has_many :recipients, dependent: :destroy

  attribute :recipients_input, :string

  enum :status, { pending: 0, processing: 1, completed: 2 }, prefix: true

  validates :title, presence: true
  validate :at_least_one_recipient, on: :create

  before_validation :build_recipients_from_input, if: -> { recipients_input.present? && recipients.empty? }

  after_create_commit -> { broadcast_prepend_later_to "campaigns", partial: "campaigns/campaign", target: "campaigns", locals: { campaign: self } }
  after_update_commit -> { broadcast_replace_later_to "campaigns", partial: "campaigns/campaign", locals: { campaign: self } }
  after_commit :broadcast_campaign_meta

  private

  def at_least_one_recipient
    errors.add(:base, "Add at least one recipient") if recipients.empty?
  end

  def build_recipients_from_input
    lines = recipients_input.to_s.split(/\r?\n/)

    lines.each do |line|
      attrs = attributes_from_line(line)
      next if attrs.blank?

      recipients.build(attrs)
    end
  end

  def attributes_from_line(line)
    trimmed = line.strip
    return if trimmed.blank?

    name, contact = parse_contact_pair(trimmed)

    if contact.blank?
      errors.add(:base, "Missing contact info for '#{trimmed}'")
      return
    end

    attrs = { name: name.presence || contact }

    if email_contact?(contact)
      attrs[:email] = contact
    elsif phone_contact?(contact)
      attrs[:phone_number] = contact
    else
      errors.add(:base, "Missing contact info for '#{trimmed}'")
      return
    end

    attrs
  end

  def parse_contact_pair(text)
    if text.match?(/<.+>/)
      name = text.split("<").first.strip
      contact = text[/<(.*)>/, 1]&.strip
      [ name, contact ]
    elsif text.include?(",")
      parts = text.split(",", 2).map(&:strip)
      [ parts[0], parts[1] ]
    else
      [ nil, text ]
    end
  end

  def email_contact?(value)
    value.include?("@")
  end

  def phone_contact?(value)
    value.gsub(/\D/, "").present?
  end

  def broadcast_campaign_meta
    broadcast_replace_later_to "campaigns_meta", target: "campaigns_count", partial: "campaigns/count", locals: { total: Campaign.count }
  end
end
