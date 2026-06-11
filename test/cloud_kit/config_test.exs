defmodule CloudKit.ConfigTest do
  use ExUnit.Case, async: true

  alias CloudKit.Config

  describe "api_path/2" do
    test "builds the path from container id and environment" do
      config = Config.load(container_id: "iCloud.com.example.app", environment: "production")

      assert Config.api_path(config, "/records/query") ==
               "/database/1/iCloud.com.example.app/production/records/query"
    end

    test "defaults to the development environment" do
      config = Config.load(container_id: "iCloud.com.example.app")
      assert Config.api_path(config, "/x") =~ "/development/x"
    end

    test "raises on missing container id" do
      config = Config.load(environment: "production")

      assert_raise ArgumentError, ~r/container_id/, fn ->
        Config.api_path(config, "/x")
      end
    end

    test "raises on container id with path characters" do
      config = Config.load(container_id: "bad/../id", environment: "production")

      assert_raise ArgumentError, ~r/container_id/, fn ->
        Config.api_path(config, "/x")
      end
    end

    test "raises on unknown environment" do
      config = Config.load(container_id: "iCloud.com.example.app", environment: "staging")

      assert_raise ArgumentError, ~r/environment/, fn ->
        Config.api_path(config, "/x")
      end
    end
  end
end
