class CreateNotifications < ActiveRecord::Migration[8.1]
  def change
    create_table :notifications do |t|
      t.string :recipient_id
      t.string :recipient_contact
      t.string :event_type
      t.string :source_service
      t.string :subject_type
      t.string :subject_id
      t.string :channel
      t.string :title
      t.text :body
      t.jsonb :metadata, null: false, default: {}
      t.string :status, null: false, default: "pending"

      t.timestamps
    end
    add_index :notifications, :recipient_id
    add_index :notifications, :event_type
    add_index :notifications, :subject_type
    add_index :notifications, :subject_id
    add_index :notifications, [ :subject_type, :subject_id ]
  end
end
