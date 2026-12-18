class DeliverNotificationWorker
  include Sidekiq::Job

  sidekiq_options queue: :delivery, retry: 5

  def perform(notification_id)
    notification = Notification.find_by(id: notification_id)
    return if notification.nil? || notification.status == "sent"

    Rails.logger.info(
      "[DeliverNotificationWorker] Delivering notification=#{notification.id} " \
      "channel=#{notification.channel} recipient_contact=#{notification.recipient_contact} " \
      "title=#{notification.title.inspect} body=#{notification.body.inspect}"
    )

    if notification.channel == "email" && notification.recipient_contact.present?
      NotificationMailer.deliver_notification(notification).deliver_now
    end

    notification.update!(status: "sent")
  end
end
