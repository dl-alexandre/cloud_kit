defmodule CloudKit.Application do
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [CloudKit.TokenCache]
    Supervisor.start_link(children, strategy: :one_for_one, name: CloudKit.Supervisor)
  end
end
