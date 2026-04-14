defmodule CloudKit.Asset do
  @moduledoc """
  Asset upload and download functionality for CloudKit.
  """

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

  @doc """
  Upload a file to CloudKit as an asset.

  This is a two-step process:
  1. Get upload URL from CloudKit
  2. Upload the file content to that URL
  """
  @spec upload(String.t(), String.t(), String.t(), keyword()) ::
          {:ok, map()} | {:error, term()}
  def upload(file_path, record_type, field_name, opts \\ [])
      when is_binary(file_path) and is_binary(record_type) and is_binary(field_name) do
    # First step: Request upload URL from CloudKit
    {config_opts, _meta, _params} = split_opts(opts)
    config = Config.load(config_opts)

    with {:ok, upload_url_info} <-
           request_upload_url(config, file_path, record_type, field_name, config_opts),
         {:ok, upload_result} <- upload_file_to_url(upload_url_info, file_path, config) do
      {:ok, upload_result}
    end
  end

  @doc """
  Download an asset from CloudKit.

  ## Parameters

    - `download_url`: The signed download URL from an asset field
    - `opts`: Download options
  """
  @spec download(String.t(), keyword()) :: {:ok, binary()} | {:error, term()}
  def download(download_url, opts \\ []) when is_binary(download_url) do
    {_config_opts, _meta, _params} = split_opts(opts)

    # Download URLs are signed and don't require authentication
    case Req.get(download_url) do
      {:ok, %Req.Response{status: status, body: body}} when status in 200..299 ->
        {:ok, body}

      {:ok, %Req.Response{status: status, body: body}} ->
        {:error, Error.from_http(status, body)}

      {:error, reason} ->
        {:error, {:transport_error, reason}}
    end
  end

  defp request_upload_url(config, file_path, record_type, field_name, config_opts) do
    file_size = File.stat!(file_path).size

    body = %{
      records: [
        %{
          recordType: record_type,
          fields: %{
            field_name => %{
              value: %{
                size: file_size
              }
            }
          }
        }
      ]
    }

    encoded_body = Jason.encode!(body)
    full_path = Config.api_path(config, "/public/assets/upload")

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

      case Req.post(req, url: full_path, body: encoded_body) do
        {:ok, %Req.Response{status: status, body: response_body}} when status in 200..299 ->
          extract_upload_url(response_body)

        {:ok, %Req.Response{status: status, body: body}} ->
          {:error, Error.from_http(status, body)}

        {:error, reason} ->
          {:error, {:transport_error, reason}}
      end
    end
  end

  defp extract_upload_url(%{"records" => [%{"fields" => fields} | _]}) do
    # Find the first field that has a downloadURL (after upload token generation)
    Enum.find_value(fields, fn {_field_name, field_data} ->
      if is_map(field_data) and field_data["value"] do
        value = field_data["value"]
        if is_map(value) and value["uploadURL"], do: {:ok, value}, else: nil
      end
    end) || {:error, :no_upload_url}
  end

  defp extract_upload_url(_), do: {:error, :invalid_response}

  defp upload_file_to_url(upload_info, file_path, config) do
    upload_url = upload_info["uploadURL"]
    content = File.read!(file_path)

    req =
      Req.new(
        headers: [
          {"content-type", "application/octet-stream"}
        ]
      )
      |> Req.merge(config.req_options)

    case Req.put(req, url: upload_url, body: content) do
      {:ok, %Req.Response{status: status}} when status in 200..299 ->
        {:ok, upload_info}

      {:ok, %Req.Response{status: status, body: body}} ->
        {:error, Error.from_http(status, body)}

      {:error, reason} ->
        {:error, {:transport_error, reason}}
    end
  end

  defp split_opts(opts) do
    {config, rest} = Keyword.split(opts, @config_keys)
    {meta, params} = Keyword.split(rest, [])
    {config, meta, params}
  end
end
