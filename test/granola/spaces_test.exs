defmodule Granola.SpacesTest do
  use ExUnit.Case, async: true

  setup do
    %{client: Granola.new(api_key: "grn_test_key", plug: {Req.Test, __MODULE__})}
  end

  defp fixture(name) do
    [__DIR__, "../support/fixtures", name] |> Path.join() |> File.read!() |> Jason.decode!()
  end

  describe "list/2" do
    test "returns spaces on success", %{client: client} do
      Req.Test.stub(__MODULE__, fn conn ->
        assert conn.request_path == "/v1/spaces"
        assert conn.query_string == ""
        Req.Test.json(conn, fixture("list_spaces.json"))
      end)

      assert {:ok, %{spaces: [space], hasMore: false}} = Granola.Spaces.list(client)
      assert space == %{id: "spa_8kTq2mWxLp4Rz7", object: "space", name: "Product team"}
    end

    test "passes query params", %{client: client} do
      Req.Test.stub(__MODULE__, fn conn ->
        assert URI.decode_query(conn.query_string) == %{"cursor" => "abc", "page_size" => "30"}
        Req.Test.json(conn, fixture("list_spaces.json"))
      end)

      assert {:ok, _} = Granola.Spaces.list(client, cursor: "abc", page_size: 30)
    end

    test "returns error tuple on non-200", %{client: client} do
      Req.Test.stub(__MODULE__, fn conn ->
        conn |> Plug.Conn.put_status(404) |> Req.Test.json(%{code: "NOT_FOUND"})
      end)

      assert {:error, %Granola.Error{status: 404, code: "NOT_FOUND"}} =
               Granola.Spaces.list(client)
    end

    test "returns error tuple on transport error", %{client: client} do
      Req.Test.stub(__MODULE__, &Req.Test.transport_error(&1, :econnrefused))

      assert {:error, %Req.TransportError{reason: :econnrefused}} = Granola.Spaces.list(client)
    end
  end

  test "stream/2 emits all spaces and sends page_size on every page", %{client: client} do
    Req.Test.stub(__MODULE__, fn conn ->
      case URI.decode_query(conn.query_string) do
        %{"page_size" => "1", "cursor" => "next"} ->
          Req.Test.json(conn, %{spaces: [%{id: "spa_b"}], hasMore: false, cursor: nil})

        query ->
          assert query == %{"page_size" => "1"}
          Req.Test.json(conn, %{spaces: [%{id: "spa_a"}], hasMore: true, cursor: "next"})
      end
    end)

    spaces = client |> Granola.Spaces.stream(page_size: 1, cursor: "ignored") |> Enum.to_list()
    assert Enum.map(spaces, & &1.id) == ["spa_a", "spa_b"]
  end
end
