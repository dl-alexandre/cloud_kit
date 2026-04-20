defmodule CloudKit.Error do
  @moduledoc "Structured error returned from the CloudKit API."

  defexception [:message, :status, :details]

  @type t :: %__MODULE__{
          message: String.t(),
          status: non_neg_integer() | nil,
          details: term()
        }

  @doc "Create an error from an HTTP response."
  @spec from_http(non_neg_integer(), term()) :: t()
  def from_http(status, body) do
    %__MODULE__{
      message: reason_for(status),
      status: status,
      details: body
    }
  end

  defp reason_for(400), do: "bad request — invalid request format or parameters"
  defp reason_for(401), do: "unauthorized — invalid or expired server key"
  defp reason_for(403), do: "forbidden — insufficient permissions or access denied"
  defp reason_for(404), do: "not found — record or zone does not exist"
  defp reason_for(409), do: "conflict — record or zone already exists"
  defp reason_for(422), do: "unprocessable — validation failed for record"
  defp reason_for(429), do: "rate limited by CloudKit API"
  defp reason_for(500), do: "internal server error — CloudKit server error"
  defp reason_for(_), do: "CloudKit API request failed"
end
