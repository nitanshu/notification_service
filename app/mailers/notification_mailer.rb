class NotificationMailer < ApplicationMailer
  default from: "noreply@microservices-lab.local"

  def order_email(notification)
    @notification = notification
    mail(
      to: notification.recipient_contact,
      subject: notification.title
    )
  end
end
