class NotificationsController < ApplicationController
  before_action -> { authenticate_internal_service!(expected_audience: "notification_service", allowed_issuers: [ "order_api" ]) }, only: [ :create ]

  def index
    notifications = Notification.order(created_at: :desc)
    render json: notifications, status: :ok
  end

  def create
    attrs = notification_params.to_h
    idempotency_key = attrs["idempotency_key"].presence || request.headers["Idempotency-Key"].presence

    if idempotency_key.present?
      if (existing = Notification.find_by(idempotency_key: idempotency_key))
        return render json: existing, status: :ok
      end

      attrs["idempotency_key"] = idempotency_key
    end

    notification = Notification.new(attrs)

    if notification.save
      render json: notification, status: :created
    else
      render json: { errors: notification.errors.full_messages }, status: :unprocessable_entity
    end
  rescue ActiveRecord::RecordNotUnique
    existing = Notification.find_by!(idempotency_key: idempotency_key)
    render json: existing, status: :ok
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
      :idempotency_key,
      metadata: {}
    )
  end
end
