defmodule CloudKit.Zone do
  @moduledoc """
  Zone struct representing a CloudKit custom zone.

  ## Fields

    - `zone_id`: Zone identifier (zone name and optional owner)
    - `sync_token`: Token for incremental sync
    - `atomic`: Whether operations in this zone are atomic
  """

  defstruct [
    :zone_id,
    :sync_token,
    :atomic
  ]

  @type t :: %__MODULE__{
          zone_id: map() | nil,
          sync_token: String.t() | nil,
          atomic: boolean() | nil
        }

  @doc """
  Decode a CloudKit zone from the API response.
  """
  @spec from_map(map()) :: t()
  def from_map(%{"zoneID" => zone_id} = data) do
    %__MODULE__{
      zone_id: zone_id,
      sync_token: data["syncToken"],
      atomic: data["atomic"]
    }
  end

  def from_map(%{} = data) do
    %__MODULE__{
      zone_id: data["zoneID"],
      sync_token: data["syncToken"],
      atomic: data["atomic"]
    }
  end

  @doc """
  Create a zone ID map for API requests.
  """
  @spec zone_id(String.t(), String.t() | nil) :: map()
  def zone_id(zone_name, owner_record_name \\ "_defaultOwner") do
    %{
      "zoneName" => zone_name,
      "ownerRecordName" => owner_record_name
    }
  end
end
