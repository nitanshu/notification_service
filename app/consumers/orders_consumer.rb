require "json"

class OrdersConsumer < ApplicationConsumer
  def consume
    messages.each do |message|
      payload = message.payload.is_a?(String) ? JSON.parse(message.payload) : message.payload
      next unless payload["event_type"] == "order.succeeded"

      order_number = payload["order_number"]
      idempotency_key = "order_api:order.succeeded:#{order_number}:email"
      next if Notification.exists?(idempotency_key: idempotency_key)

      Notification.create!(
        idempotency_key: idempotency_key,
        recipient_id: payload["customer_id"].to_s,
        recipient_contact: payload["customer_email"],
        event_type: "order.succeeded",
        source_service: "order_api",
        subject_type: "Order",
        subject_id: order_number,
        channel: "email",
        title: "Order Placed Successfully",
        body: "Your order #{order_number} for Rs. #{payload['total_amount']} has been placed and confirmed.",
        metadata: {
          status: payload["status"],
          items: payload["items"]
        }
      )

      Rails.logger.info("[notification_service] #{order_number} -> notification created for order.succeeded")
    rescue ActiveRecord::RecordNotUnique
      Rails.logger.info("[notification_service] Duplicate ignored for idempotency_key=#{idempotency_key}")
    end
  end
end
