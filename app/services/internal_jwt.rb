class InternalJwt
  ALGORITHM = "HS256"

  def self.encode(audience:, issuer:, exp: 5.minutes.from_now)
    payload = {
      iss: issuer,
      aud: audience,
      iat: Time.current.to_i,
      exp: exp.to_i
    }
    JWT.encode(payload, secret, ALGORITHM)
  end

  def self.decode(token, expected_audience:, allowed_issuers:)
    decoded, = JWT.decode(
      token,
      secret,
      true,
      {
        algorithm: ALGORITHM,
        verify_iss: true,
        iss: Array(allowed_issuers),
        verify_aud: true,
        aud: expected_audience,
        verify_expiration: true
      }
    )
    ActiveSupport::HashWithIndifferentAccess.new(decoded)
  rescue JWT::DecodeError
    nil
  end

  def self.secret
    ENV.fetch("INTERNAL_JWT_SECRET")
  end
  private_class_method :secret
end
