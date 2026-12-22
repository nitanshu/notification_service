require "json"

class InventoryConsumer < ApplicationConsumer
  HANDLED_EVENTS = %w[inventory.reserved inventory.out_of_stock].freeze

  def consume
    messages.each do |message|
      payload = message.payload.is_a?(String) ? JSON.parse(message.payload) : message.payload
      event_type = payload["event_type"]
      next unless HANDLED_EVENTS.include?(event_type)

      order_number = payload["order_number"]
      key = "inventory_service:#{event_type}:#{order_number}:email"
      next if Notification.exists?(idempotency_key: key)

      title, body = build_copy(event_type, order_number)

      Notification.create!(
        idempotency_key: key,
        recipient_id: payload["customer_id"].to_s,
        recipient_contact: payload["customer_email"],
        event_type: event_type,
        source_service: "inventory_service",
        subject_type: "Order",
        subject_id: order_number,
        channel: "email",
        title: title,
        body: body,
        metadata: { items: payload["items"] }
      )

      Rails.logger.info(
        "[notification_service InventoryConsumer] Created notification for order=#{order_number} event=#{event_type}"
      )
    rescue ActiveRecord::RecordNotUnique
      Rails.logger.info(
        "[notification_service InventoryConsumer] Duplicate ignored for idempotency_key=#{key}"
      )
    end
  end

  private

  def build_copy(event_type, order_number)
    if event_type == "inventory.reserved"
      [
        "Order Confirmed",
        "Your order #{order_number} has been confirmed and stock is reserved."
      ]
    else
      [
        "Order Out of Stock",
        "Unfortunately, your order #{order_number} could not be fulfilled because one or more items are out of stock."
      ]
    end
  end
end
