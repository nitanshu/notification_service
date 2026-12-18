class Notification < ApplicationRecord
  after_commit :enqueue_delivery, on: :create

  private

  def enqueue_delivery
    DeliverNotificationWorker.perform_async(id)
  end
end

