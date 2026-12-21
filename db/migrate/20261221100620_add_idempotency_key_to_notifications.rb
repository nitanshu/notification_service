class AddIdempotencyKeyToNotifications < ActiveRecord::Migration[8.1]
  def change
    add_column :notifications, :idempotency_key, :string
    add_index :notifications, :idempotency_key, unique: true
  end
end
