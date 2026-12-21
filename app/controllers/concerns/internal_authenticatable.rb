module InternalAuthenticatable
  extend ActiveSupport::Concern

  private

  def authenticate_internal_service!(expected_audience:, allowed_issuers:)
    header = request.headers["Authorization"]
    token = header&.match(/\ABearer\s+(.+)\z/i)&.captures&.first
    payload = token.present? ? InternalJwt.decode(token, expected_audience: expected_audience, allowed_issuers: allowed_issuers) : nil

    if payload
      @calling_service = payload[:iss]
      return
    end

    render json: { error: "Unauthorized" }, status: :unauthorized
  end
end
