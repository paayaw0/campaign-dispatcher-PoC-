# frozen_string_literal: true

class Campaign < ApplicationRecord
  has_many :recipients, dependent: :destroy

  enum status: { pending: 0, processing: 1, completed: 2 }, _prefix: true

  validates :title, presence: true
end
