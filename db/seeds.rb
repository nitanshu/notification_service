# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Example:
#
#   ["Action", "Comedy", "Drama", "Horror"].each do |genre_name|
#     MovieGenre.find_or_create_by!(name: genre_name)
#   end

Notification.find_or_create_by!(
  source_service: "order_api",
  event_type: "order.created",
  subject_type: "Order",
  subject_id: "ORD-1000"
) do |n|
  n.recipient_id = "1"
  n.recipient_contact = "rahul@example.com"
  n.channel = "email"
  n.title = "Order Confirmed"
  n.body = "Your order ORD-1000 has been confirmed."
  n.metadata = { total_amount: 4500.0, currency: "INR" }
  n.status = "sent"
end

Notification.find_or_create_by!(
  source_service: "cart_service",
  event_type: "cart.item_added",
  subject_type: "Cart",
  subject_id: "CART-88"
) do |n|
  n.recipient_id = "2"
  n.recipient_contact = "priya@example.com"
  n.channel = "in_app"
  n.title = "Item added to cart"
  n.body = "You added Wireless Mouse (MS-202) to your cart."
  n.metadata = { sku: "MS-202", quantity: 1 }
  n.status = "pending"
end

puts "Seeded notification_service: #{Notification.count} notifications"
