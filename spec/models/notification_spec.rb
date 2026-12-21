require "rails_helper"

RSpec.describe Notification, type: :model do
  before do
    Sidekiq.testing!(:fake)
    DeliverNotificationWorker.clear
  end

  it "enqueues DeliverNotificationWorker after commit on create" do
    notification = Notification.create!(
      recipient_id: "user-1",
      recipient_contact: "user@example.com",
      event_type: "order.created",
      source_service: "order_service",
      subject_type: "Order",
      subject_id: "42",
      channel: "email",
      title: "Hello",
      body: "World",
      metadata: { order_total: 100 }
    )

    expect(DeliverNotificationWorker.jobs.size).to eq(1)
    expect(DeliverNotificationWorker.jobs.first["args"]).to eq([ notification.id ])
  end
end
