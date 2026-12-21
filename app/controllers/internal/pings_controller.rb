module Internal
  class PingsController < ApplicationController
    before_action -> { authenticate_internal_service!(expected_audience: "notification_service", allowed_issuers: [ "order_api" ]) }

    def show
      render json: { status: "ok", service: "notification_service", caller: @calling_service }, status: :ok
    end
  end
end
