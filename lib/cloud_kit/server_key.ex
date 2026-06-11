defmodule CloudKit.ServerKey do
  @moduledoc """
  CloudKit Server Key token generation.

  CloudKit uses a server key (ECDSA P-256 private key) to authenticate API requests.
  The JWT is signed ES256 and contains the container ID and server key ID.
  """

  alias CloudKit.Config

  @type signed_headers :: [{String.t(), String.t()}]

  @type jwt :: String.t()

  @doc "Build and sign the CloudKit Server Key JWT (ES256)."
  @spec generate_jwt(keyword()) :: {:ok, jwt} | {:error, term()}
  def generate_jwt(opts \\ []) do
    config = Config.load(opts)
    now = System.system_time(:second)

    with {:ok, container_id} <- require_field(config.container_id, :container_id),
         {:ok, server_key_id} <- require_field(config.server_key_id, :server_key_id) do
      claims = %{
        "iss" => server_key_id,
        "iat" => now,
        "exp" => now + config.token_ttl_seconds,
        "sub" => container_id
      }

      header = %{
        "alg" => "ES256",
        "kid" => server_key_id,
        "typ" => "JWT"
      }

      try do
        jwk = Config.private_key_pem!(config) |> JOSE.JWK.from_pem()
        {_, compact} = JOSE.JWT.sign(jwk, header, claims) |> JOSE.JWS.compact()
        {:ok, compact}
      rescue
        e in [ArgumentError, MatchError, ErlangError, File.Error] ->
          {:error, {:token_generation_failed, Exception.message(e)}}
      end
    end
  end

  @doc "Generate the CloudKit Server Key token for API access."
  @spec access_token(keyword()) :: {:ok, String.t()} | {:error, term()}
  def access_token(opts \\ []) do
    # CloudKit uses the JWT directly as the token
    generate_jwt(opts)
  end

  @doc """
  Like `access_token/1` but also returns the unix-epoch expiry time, for cache use.
  """
  @spec access_token_with_expiry(keyword()) ::
          {:ok, String.t(), integer()} | {:error, term()}
  def access_token_with_expiry(opts \\ []) do
    config = Config.load(opts)

    with {:ok, token} <- generate_jwt(opts) do
      expires_at = System.system_time(:second) + config.token_ttl_seconds
      {:ok, token, expires_at}
    end
  end

  @doc "Build CloudKit's signed request headers for a request subpath and body."
  @spec signed_headers(String.t(), binary(), keyword()) ::
          {:ok, signed_headers()} | {:error, term()}
  def signed_headers(subpath, body \\ "", opts \\ [])

  def signed_headers(subpath, body, opts) when is_binary(subpath) and is_binary(body) do
    config = Config.load(opts)
    date = request_date()

    with {:ok, key_id} <- require_field(config.server_key_id, :server_key_id),
         {:ok, signature} <- sign_request(date, body, subpath, config) do
      {:ok,
       [
         {"x-apple-cloudkit-request-keyid", key_id},
         {"x-apple-cloudkit-request-iso8601date", date},
         {"x-apple-cloudkit-request-signaturev1", signature}
       ]}
    end
  end

  defp sign_request(date, body, subpath, config) do
    payload = [date, body_hash(body), subpath] |> Enum.join(":")

    try do
      private_key = load_private_key(config)
      signature = :public_key.sign(payload, :sha256, private_key) |> Base.encode64()
      {:ok, signature}
    rescue
      e in [ArgumentError, MatchError, ErlangError, File.Error] ->
        {:error, {:signature_generation_failed, Exception.message(e)}}
    end
  end

  defp load_private_key(config) do
    [pem_entry | _] =
      config |> Config.private_key_pem!() |> :public_key.pem_decode()

    :public_key.pem_entry_decode(pem_entry)
  end

  defp body_hash(body) do
    :crypto.hash(:sha256, body) |> Base.encode64()
  end

  defp request_date do
    DateTime.utc_now()
    |> DateTime.truncate(:second)
    |> DateTime.to_iso8601()
  end

  defp require_field(nil, name), do: {:error, {:missing_config, name}}
  defp require_field("", name), do: {:error, {:missing_config, name}}
  defp require_field(value, _), do: {:ok, value}
end
