require "rails_helper"

RSpec.describe "Notifications API", type: :request do
  before do
    Sidekiq.testing!(:fake)
    DeliverNotificationWorker.clear
    ActionMailer::Base.deliveries.clear
  end

  describe "GET /up" do
    it "returns 200 OK" do
      get "/up"
      expect(response).to have_http_status(:ok)
    end
  end

  describe "POST /notifications" do
    let(:internal_headers) do
      token = InternalJwt.encode(issuer: "order_api", audience: "notification_service")
      { "Authorization" => "Bearer #{token}" }
    end

    let(:valid_payload) do
      {
        recipient_id: "user-99",
        recipient_contact: "user99@example.com",
        event_type: "payment.succeeded",
        source_service: "payment_service",
        subject_type: "Payment",
        subject_id: "pay-1",
        channel: "email",
        title: "Payment Received",
        body: "Thank you for your payment.",
        metadata: { amount: 2500, currency: "USD" }
      }
    end

    it "returns 401 Unauthorized when Authorization header is missing" do
      post "/notifications", params: valid_payload, as: :json
      expect(response).to have_http_status(:unauthorized)
    end

    it "returns 401 Unauthorized when token has wrong audience or issuer" do
      wrong_aud = InternalJwt.encode(issuer: "order_api", audience: "order_api")
      post "/notifications", params: valid_payload, headers: { "Authorization" => "Bearer #{wrong_aud}" }, as: :json
      expect(response).to have_http_status(:unauthorized)

      wrong_iss = InternalJwt.encode(issuer: "inventory_service", audience: "notification_service")
      post "/notifications", params: valid_payload, headers: { "Authorization" => "Bearer #{wrong_iss}" }, as: :json
      expect(response).to have_http_status(:unauthorized)
    end

    it "creates a notification, enqueues delivery worker, and returns 201 Created" do
      expect {
        post "/notifications", params: valid_payload, headers: internal_headers, as: :json
      }.to change(Notification, :count).by(1)

      expect(response).to have_http_status(:created)

      json = JSON.parse(response.body)
      expect(json["recipient_id"]).to eq("user-99")
      expect(json["recipient_contact"]).to eq("user99@example.com")
      expect(json["event_type"]).to eq("payment.succeeded")
      expect(json["source_service"]).to eq("payment_service")
      expect(json["subject_type"]).to eq("Payment")
      expect(json["subject_id"]).to eq("pay-1")
      expect(json["channel"]).to eq("email")
      expect(json["title"]).to eq("Payment Received")
      expect(json["body"]).to eq("Thank you for your payment.")
      expect(json["metadata"]).to eq("amount" => 2500, "currency" => "USD")
      expect(json["status"]).to eq("pending")

      expect(DeliverNotificationWorker.jobs.size).to eq(1)
      expect(DeliverNotificationWorker.jobs.first["args"]).to eq([ json["id"] ])

      DeliverNotificationWorker.drain
      expect(Notification.find(json["id"]).status).to eq("sent")
      expect(ActionMailer::Base.deliveries.size).to eq(1)
      expect(ActionMailer::Base.deliveries.last.to).to eq([ "user99@example.com" ])
    end

    it "is idempotent when retrying with the same Idempotency-Key header" do
      headers = internal_headers.merge("Idempotency-Key" => "order-123-created")

      expect {
        post "/notifications", params: valid_payload, headers: headers, as: :json
      }.to change(Notification, :count).by(1)
      expect(response).to have_http_status(:created)
      first_id = JSON.parse(response.body)["id"]

      expect {
        post "/notifications", params: valid_payload, headers: headers, as: :json
      }.not_to change(Notification, :count)
      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)["id"]).to eq(first_id)

      expect(DeliverNotificationWorker.jobs.size).to eq(1)
      DeliverNotificationWorker.drain
      expect(ActionMailer::Base.deliveries.size).to eq(1)
    end

    it "is idempotent when retrying with the same idempotency_key param" do
      payload = valid_payload.merge(idempotency_key: "order-456-created")

      expect {
        post "/notifications", params: payload, headers: internal_headers, as: :json
      }.to change(Notification, :count).by(1)
      expect(response).to have_http_status(:created)
      first_id = JSON.parse(response.body)["id"]

      expect {
        post "/notifications", params: payload, headers: internal_headers, as: :json
      }.not_to change(Notification, :count)
      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)["id"]).to eq(first_id)

      expect(DeliverNotificationWorker.jobs.size).to eq(1)
    end

    it "returns 422 Unprocessable Entity when save fails" do
      allow_any_instance_of(Notification).to receive(:save).and_return(false)

      post "/notifications", params: { recipient_id: "user-1" }, headers: internal_headers, as: :json

      expect(response).to have_http_status(422)
    end
  end

  describe "GET /notifications" do
    it "lists notifications ordered by created_at desc" do
      Notification.delete_all
      older = Notification.create!(recipient_id: "u1", title: "Older", created_at: 2.hours.ago)
      newer = Notification.create!(recipient_id: "u2", title: "Newer", created_at: 1.hour.ago)

      get "/notifications", as: :json

      expect(response).to have_http_status(:ok)
      json = JSON.parse(response.body)
      expect(json.map { |n| n["id"] }).to eq([ newer.id, older.id ])
    end
  end
end
