class NotificationsController < ApplicationController
  before_action -> { authenticate_internal_service!(expected_audience: "notification_service", allowed_issuers: [ "order_api" ]) }, only: [ :create ]

  def index
    notifications = Notification.order(created_at: :desc)
    render json: notifications, status: :ok
  end

  def create
    notification = Notification.new(notification_params)

    if notification.save
      render json: notification, status: :created
    else
      render json: { errors: notification.errors.full_messages }, status: :unprocessable_entity
    end
  end

  private

  def notification_params
    source = params[:notification].is_a?(ActionController::Parameters) ? params.require(:notification) : params
    source.permit(
      :recipient_id,
      :recipient_contact,
      :event_type,
      :source_service,
      :subject_type,
      :subject_id,
      :channel,
      :title,
      :body,
      metadata: {}
    )
  end
end
