defmodule CloudKit.Client do
  @moduledoc false

  alias CloudKit.{Config, Error, ServerKey}

  @config_keys [
    :container_id,
    :environment,
    :server_key_id,
    :private_key,
    :private_key_path,
    :base_url,
    :token_ttl_seconds,
    :req_options
  ]

  @doc "Make an authenticated GET request to the CloudKit API."
  @spec get(String.t(), keyword()) :: {:ok, term()} | {:error, term()}
  def get(path, opts) do
    {config_opts, _meta, params} = split_opts(opts)
    config = Config.load(config_opts)
    full_path = Config.api_path(config, path)

    with {:ok, signed_headers} <- ServerKey.signed_headers(full_path, "", config_opts) do
      req =
        Req.new(
          base_url: config.base_url,
          headers: [{"accept", "application/json"} | signed_headers]
        )
        |> Req.merge(config.req_options)

      req
      |> Req.get(url: full_path, params: Map.new(params))
      |> normalize()
    end
  end

  @doc "Make an authenticated POST request to the CloudKit API."
  @spec post(String.t(), map(), keyword()) :: {:ok, term()} | {:error, term()}
  def post(path, body, opts) do
    {config_opts, _meta, _params} = split_opts(opts)
    config = Config.load(config_opts)
    full_path = Config.api_path(config, path)
    encoded_body = Jason.encode!(body)

    with {:ok, signed_headers} <- ServerKey.signed_headers(full_path, encoded_body, config_opts) do
      req =
        Req.new(
          base_url: config.base_url,
          headers: [
            {"accept", "application/json"},
            {"content-type", "application/json"}
            | signed_headers
          ]
        )
        |> Req.merge(config.req_options)

      req
      |> Req.post(url: full_path, body: encoded_body)
      |> normalize()
    end
  end

  defp split_opts(opts) do
    {config, rest} = Keyword.split(opts, @config_keys)
    {meta, params} = Keyword.split(rest, [])
    {config, meta, params}
  end

  defp normalize({:ok, %Req.Response{status: status, body: body}})
       when status in 200..299 do
    {:ok, body}
  end

  defp normalize({:ok, %Req.Response{status: status, body: body}}),
    do: {:error, Error.from_http(status, body)}

  defp normalize({:error, reason}),
    do: {:error, {:transport_error, reason}}
end
