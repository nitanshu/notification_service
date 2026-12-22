require "json"

class OrdersConsumer < ApplicationConsumer
  HANDLED_EVENTS = %w[order.succeeded order.failed].freeze

  def consume
    messages.each do |message|
      payload = message.payload.is_a?(String) ? JSON.parse(message.payload) : message.payload
      event_type = payload["event_type"]
      next unless HANDLED_EVENTS.include?(event_type)

      Rails.logger.info("[notification_service][OrdersConsumer#consume] Received event=#{event_type} order=#{payload['order_number']}")
      order_number = payload["order_number"]
      idempotency_key = "order_api:#{event_type}:#{order_number}:email"
      next if Notification.exists?(idempotency_key: idempotency_key)

      attrs = build_notification_attributes(event_type, order_number, payload)

      Notification.create!(
        idempotency_key: idempotency_key,
        recipient_id: payload["customer_id"].to_s,
        recipient_contact: payload["customer_email"],
        event_type: event_type,
        source_service: "order_api",
        subject_type: "Order",
        subject_id: order_number,
        channel: "email",
        title: attrs[:title],
        body: attrs[:body],
        metadata: attrs[:metadata]
      )

      Rails.logger.info("[notification_service] #{order_number} -> notification created for #{event_type}")
    rescue ActiveRecord::RecordNotUnique
      Rails.logger.info("[notification_service] Duplicate ignored for idempotency_key=#{idempotency_key}")
    end
  end

  private

  def build_notification_attributes(event_type, order_number, payload)
    if event_type == "order.succeeded"
      {
        title: "Order Placed Successfully",
        body: "Your order #{order_number} for Rs. #{payload['total_amount']} has been placed and confirmed.",
        metadata: { status: payload["status"], items: payload["items"] }
      }
    else
      {
        title: "Order Cancelled - Out of Stock",
        body: "Sorry, your order #{order_number} for Rs. #{payload['total_amount']} could not be completed because one or more items are out of stock.",
        metadata: { status: payload["status"], reason: payload["reason"], items: payload["items"] }
      }
    end
  end
end
