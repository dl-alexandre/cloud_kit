defmodule CloudKit.Record do
  @moduledoc """
  Record struct representing a CloudKit record.

  ## Fields

    - `record_name`: Unique record name (ID)
    - `record_type`: The record type/schema name
    - `fields`: Map of field names to CloudKit field values
    - `record_change_tag`: Version tag for conflict detection
    - `created`: Creation timestamp and user info
    - `modified`: Modification timestamp and user info
  """

  defstruct [
    :record_name,
    :record_type,
    :fields,
    :record_change_tag,
    :created,
    :modified
  ]

  @type t :: %__MODULE__{
          record_name: String.t() | nil,
          record_type: String.t() | nil,
          fields: map() | nil,
          record_change_tag: String.t() | nil,
          created: map() | nil,
          modified: map() | nil
        }

  @doc """
  Decode a CloudKit record from the API response.
  """
  @spec from_map(map()) :: t()
  def from_map(%{"recordName" => name} = data) do
    %__MODULE__{
      record_name: name,
      record_type: data["recordType"],
      fields: data["fields"] || %{},
      record_change_tag: data["recordChangeTag"],
      created: data["created"],
      modified: data["modified"]
    }
  end

  def from_map(%{} = data) do
    %__MODULE__{
      record_name: data["recordName"],
      record_type: data["recordType"],
      fields: data["fields"] || %{},
      record_change_tag: data["recordChangeTag"],
      created: data["created"],
      modified: data["modified"]
    }
  end

  @doc """
  Build a field value map for CloudKit records.

  ## Field Types

    - `STRING`
    - `INT64`
    - `DOUBLE`
    - `BOOLEAN`
    - `TIMESTAMP`
    - `ASSET`
    - `LOCATION`
    - `REFERENCE`
    - `STRING_LIST`
    - `INT64_LIST`
    - `DOUBLE_LIST`

  ## Examples

      CloudKit.Record.field_value("Hello", "STRING")
      CloudKit.Record.field_value(42, "INT64")
      CloudKit.Record.field_value(3.14, "DOUBLE")
      CloudKit.Record.field_value(true, "BOOLEAN")
  """
  @spec field_value(any(), String.t()) :: map()
  def field_value(value, type) do
    %{"value" => value, "type" => type}
  end
end
