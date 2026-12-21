class NotificationMailer < ApplicationMailer
  default from: ENV.fetch("MAILER_FROM", "notifications@example.com")

  def order_email(notification)
    mail(
      to: notification.recipient_contact,
      subject: notification.title.presence || "Notification",
      body: notification.body.to_s,
      content_type: "text/plain"
    )
  end

  alias_method :deliver_notification, :order_email
end
