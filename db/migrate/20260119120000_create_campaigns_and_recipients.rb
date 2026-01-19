# frozen_string_literal: true

class CreateCampaignsAndRecipients < ActiveRecord::Migration[8.0]
  def change
    create_table :campaigns do |t|
      t.string :title, null: false
      t.integer :status, null: false, default: 0

      t.timestamps
    end

    create_table :recipients do |t|
      t.references :campaign, null: false, foreign_key: true
      t.string :name, null: false
      t.string :email
      t.string :phone_number
      t.integer :status, null: false, default: 0

      t.timestamps
    end

    add_index :campaigns, :status
    add_index :recipients, :status
  end
end
