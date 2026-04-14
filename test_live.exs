#!/usr/bin/env elixir

# CloudKit Real API Test Script
# This verifies your credentials work with Apple's CloudKit API

Mix.install([
  {:cloud_kit, path: "."},
  {:dotenv, "~> 3.0"}
])

require Logger

Dotenv.load()

defmodule CloudKitLiveTest do
  def run do
    IO.puts("=" <> String.duplicate("=", 70))
    IO.puts("CLOUDKIT LIVE API TEST")
    IO.puts("=" <> String.duplicate("=", 70))
    IO.puts("")

    # Configure CloudKit from environment
    Application.put_env(:cloud_kit, :container_id, System.get_env("CLOUDKIT_CONTAINER_ID"))

    Application.put_env(
      :cloud_kit,
      :environment,
      System.get_env("CLOUDKIT_ENVIRONMENT") || "development"
    )

    Application.put_env(:cloud_kit, :server_key_id, System.get_env("CLOUDKIT_SERVER_KEY_ID"))

    Application.put_env(
      :cloud_kit,
      :private_key_path,
      System.get_env("CLOUDKIT_PRIVATE_KEY_PATH")
    )

    # Start required applications
    {:ok, _} = Application.ensure_all_started(:cloud_kit)
    IO.puts("✅ CloudKit application started")
    IO.puts("")

    # Check config
    IO.puts("Configuration:")
    IO.puts("  Container ID: #{System.get_env("CLOUDKIT_CONTAINER_ID") || "NOT SET"}")

    IO.puts(
      "  Key ID: #{String.slice(System.get_env("CLOUDKIT_SERVER_KEY_ID") || "NOT SET", 0, 20)}..."
    )

    IO.puts("  Environment: #{System.get_env("CLOUDKIT_ENVIRONMENT") || "development"}")
    IO.puts("")

    # Show API path
    alias CloudKit.Config
    config = Config.load([])
    IO.puts("API Configuration:")
    IO.puts("  Base URL: #{config.base_url}")
    IO.puts("  API Path: #{Config.api_path(config, "/public/zones/list")}")
    IO.puts("")

    # Test 1: Token generation
    IO.puts("► Test 1: JWT Token Generation")
    IO.puts(String.duplicate("-", 50))

    case CloudKit.ServerKey.generate_jwt([]) do
      {:ok, jwt} ->
        IO.puts("✅ Token generated successfully")
        IO.puts("   Length: #{String.length(jwt)} characters")
        IO.puts("   Preview: #{String.slice(jwt, 0, 50)}...")
        IO.puts("")

        # Test 2: List zones in the public database
        IO.puts("► Test 2: List Zones")
        IO.puts(String.duplicate("-", 50))

        case CloudKit.list_zones() do
          {:ok, zones} when is_list(zones) ->
            IO.puts("✅ Successfully connected to CloudKit!")
            IO.puts("   Found #{length(zones)} zone(s)")

            Enum.each(zones, fn zone ->
              zone_name = get_in(zone, ["zoneID", "zoneName"]) || "unknown"
              zone_type = get_in(zone, ["zoneID", "zoneType"]) || "unknown"
              IO.puts("   - #{zone_name} (#{zone_type})")
            end)

            IO.puts("")
            IO.puts("🎉 All tests passed! Your CloudKit credentials work!")

          {:error, %CloudKit.Error{status: 401} = error} ->
            IO.puts("❌ Authentication failed (401)")
            IO.puts("   Your Server Key may not have permission for this container")
            IO.puts("   Message: #{error.message}")

          {:error, %CloudKit.Error{} = error} ->
            IO.puts("⚠️  CloudKit returned: #{error.status}")
            IO.puts("   Message: #{error.message}")

            if error.details do
              IO.puts("   Details: #{inspect(error.details) |> String.slice(0, 200)}")
            end

            IO.puts("")

          {:error, reason} ->
            IO.puts("❌ Zone listing failed")
            IO.puts("   Reason: #{inspect(reason)}")
        end

      {:error, {:missing_config, field}} ->
        IO.puts("❌ Missing configuration: #{field}")
        IO.puts("   Make sure CLOUDKIT_CONTAINER_ID and CLOUDKIT_SERVER_KEY_ID are set")

      {:error, reason} ->
        IO.puts("❌ Token generation failed")
        IO.puts("   Reason: #{inspect(reason)}")
    end

    IO.puts("")
    IO.puts("=" <> String.duplicate("=", 70))
    IO.puts("Test complete")
    IO.puts("=" <> String.duplicate("=", 70))
  end
end

CloudKitLiveTest.run()
