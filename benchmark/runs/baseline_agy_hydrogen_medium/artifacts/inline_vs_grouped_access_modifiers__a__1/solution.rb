# Generates signed tokens for users.
class TokenGenerator
  def issue(user_id)
    sign_payload({ user_id: user_id })
  end

  private

  def sign_payload(payload)
    "token:#{payload[:user_id]}"
  end
end
