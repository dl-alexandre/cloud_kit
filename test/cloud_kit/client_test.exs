defmodule CloudKit.ClientTest do
  @moduledoc """
  Tests for CloudKit.Client module using Bypass for HTTP mocking.
  """

  use ExUnit.Case, async: false

  alias CloudKit.Client

  setup do
    bypass = Bypass.open()
    private_key = CloudKit.TestKey.generate_private_key()

    # Configure the application env for the test
    original_env = Application.get_all_env(:cloud_kit)

    Application.put_all_env(
      cloud_kit: [
        container_id: "iCloud.com.example.test",
        environment: "development",
        server_key_id: "test-key-id",
        private_key: private_key,
        base_url: "http://localhost:#{bypass.port}",
        req_options: [retry: false]
      ]
    )

    # Clear the TokenCache before each test
    CloudKit.TokenCache.clear()

    on_exit(fn ->
      # Restore original env
      Application.put_all_env(cloud_kit: original_env)
    end)

    {:ok, %{bypass: bypass}}
  end

  describe "get/2" do
    test "successfully makes authenticated request", %{bypass: bypass} do
      Bypass.expect(bypass, fn conn ->
        assert conn.method == "GET"
        # CloudKit uses a special path format
        assert conn.request_path ==
                 "/database/1/iCloud.com.example.test/development/public/records/query"

        headers = Enum.map(conn.req_headers, fn {k, _} -> k end)
        assert "x-apple-cloudkit-request-keyid" in headers
        assert "x-apple-cloudkit-request-iso8601date" in headers
        assert "x-apple-cloudkit-request-signaturev1" in headers

        Plug.Conn.resp(conn, 200, Jason.encode!(%{"records" => []}))
      end)

      assert {:ok, body} = Client.get("/public/records/query", [])
      # Req returns the body as a string, so we need to parse it
      assert Jason.decode!(body) == %{"records" => []}
    end

    test "handles 4xx errors", %{bypass: bypass} do
      Bypass.expect(bypass, fn conn ->
        Plug.Conn.resp(
          conn,
          404,
          Jason.encode!(%{
            "errors" => [
              %{
                "reason" => "NOT_FOUND",
                "message" => "Record not found"
              }
            ]
          })
        )
      end)

      assert {:error, %CloudKit.Error{status: 404}} =
               Client.get("/public/records/lookup", [])
    end

    test "handles 5xx errors", %{bypass: bypass} do
      Bypass.expect(bypass, fn conn ->
        Plug.Conn.resp(
          conn,
          500,
          Jason.encode!(%{
            "errors" => [
              %{
                "reason" => "INTERNAL_ERROR",
                "message" => "Internal server error"
              }
            ]
          })
        )
      end)

      assert {:error, %CloudKit.Error{status: 500}} =
               Client.get("/public/records", [])
    end

    test "handles network errors", %{bypass: bypass} do
      Bypass.down(bypass)

      assert {:error, {:transport_error, _}} =
               Client.get("/public/records", [])
    end

    test "uses override options", %{bypass: bypass} do
      Bypass.expect(bypass, fn conn ->
        assert conn.request_path == "/database/1/custom-container/production/public/records/query"
        Plug.Conn.resp(conn, 200, "{}")
      end)

      # Override container_id and environment via options
      assert {:ok, _} =
               Client.get("/public/records/query",
                 container_id: "custom-container",
                 environment: "production"
               )
    end
  end

  describe "post/3" do
    test "successfully makes authenticated POST request", %{bypass: bypass} do
      Bypass.expect(bypass, fn conn ->
        assert conn.method == "POST"
        {:ok, body, conn} = Plug.Conn.read_body(conn)
        assert Jason.decode!(body) == %{"query" => %{}}

        headers = Enum.map(conn.req_headers, fn {k, _} -> k end)
        assert "x-apple-cloudkit-request-keyid" in headers
        assert "x-apple-cloudkit-request-iso8601date" in headers
        assert "x-apple-cloudkit-request-signaturev1" in headers
        assert "content-type" in headers

        Plug.Conn.resp(conn, 201, Jason.encode!(%{"recordName" => "test"}))
      end)

      assert {:ok, body} = Client.post("/public/records/query", %{"query" => %{}}, [])
      assert Jason.decode!(body) == %{"recordName" => "test"}
    end
  end
end
