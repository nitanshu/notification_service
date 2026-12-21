require "rails_helper"

RSpec.describe "Internal Ping", type: :request do
  describe "GET /internal/ping" do
    it "returns 200 OK with valid order_api JWT" do
      token = InternalJwt.encode(issuer: "order_api", audience: "notification_service")

      get "/internal/ping", headers: { "Authorization" => "Bearer #{token}" }

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body).to eq(
        "status" => "ok",
        "service" => "notification_service",
        "caller" => "order_api"
      )
    end

    it "returns 401 Unauthorized when token is missing or has wrong audience" do
      get "/internal/ping"
      expect(response).to have_http_status(:unauthorized)

      wrong_token = InternalJwt.encode(issuer: "order_api", audience: "order_api")
      get "/internal/ping", headers: { "Authorization" => "Bearer #{wrong_token}" }
      expect(response).to have_http_status(:unauthorized)
    end
  end
end
