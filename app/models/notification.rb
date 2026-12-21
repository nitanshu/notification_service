class Notification < ApplicationRecord
  validates :idempotency_key, uniqueness: true, allow_nil: true

  after_commit :enqueue_delivery, on: :create

  private

  def enqueue_delivery
    DeliverNotificationWorker.perform_async(id)
  end
end
