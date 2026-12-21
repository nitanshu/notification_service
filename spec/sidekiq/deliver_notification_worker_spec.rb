require "rails_helper"

RSpec.describe DeliverNotificationWorker do
  before do
    Sidekiq.testing!(:fake)
    described_class.clear
    ActionMailer::Base.deliveries.clear
  end

  it "configures queue :delivery and retry 5" do
    options = described_class.get_sidekiq_options
    expect(options["queue"]).to eq(:delivery)
    expect(options["retry"]).to eq(5)
  end

  it "logs delivery details, sends email, and updates status to sent" do
    notification = Notification.create!(
      recipient_id: "user-1",
      recipient_contact: "user@example.com",
      event_type: "order.created",
      source_service: "order_service",
      subject_type: "Order",
      subject_id: "123",
      channel: "email",
      title: "Order Confirmed",
      body: "Your order #123 is confirmed."
    )

    allow(Rails.logger).to receive(:info)
    expect(Rails.logger).to receive(:info).with(
      include("email", "user@example.com", "Order Confirmed", "Your order #123 is confirmed.")
    ).once

    described_class.new.perform(notification.id)
    expect(notification.reload.status).to eq("sent")

    expect(ActionMailer::Base.deliveries.size).to eq(1)
    mail = ActionMailer::Base.deliveries.last
    expect(mail.to).to eq([ "user@example.com" ])
    expect(mail.subject).to eq("Order Confirmed")
    expect(mail.body.encoded).to include("Your order #123 is confirmed.")
  end

  it "returns early when notification is missing" do
    expect(Rails.logger).not_to receive(:info)
    expect { described_class.new.perform(-1) }.not_to raise_error
    expect(ActionMailer::Base.deliveries).to be_empty
  end

  it "returns early when notification is already sent" do
    notification = Notification.create!(
      recipient_id: "user-2",
      recipient_contact: "user2@example.com",
      channel: "email",
      title: "Already sent",
      body: "Body",
      status: "sent"
    )

    expect(Rails.logger).not_to receive(:info)
    described_class.new.perform(notification.id)
    expect(notification.reload.status).to eq("sent")
    expect(ActionMailer::Base.deliveries).to be_empty
  end
end
