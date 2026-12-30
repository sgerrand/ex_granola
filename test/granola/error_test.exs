defmodule Granola.ErrorTest do
  use ExUnit.Case, async: true

  alias Granola.Error

  @body %{
    "code" => "VALIDATION_ERROR",
    "message" => "Invalid query parameters",
    "details" => [%{"field" => "page_size", "issue" => "Too big"}],
    "requestId" => "0c6f3f0e",
    "timestamp" => "2026-01-27T15:30:00.000Z"
  }

  defp error(body, keys) do
    Req.Test.stub(__MODULE__, fn conn ->
      conn |> Plug.Conn.put_status(400) |> Req.Test.json(body)
    end)

    client = Granola.new(api_key: "grn_test", keys: keys, plug: {Req.Test, __MODULE__})
    assert {:error, error} = Granola.Notes.list(client)
    error
  end

  test "holds each part of the response" do
    assert %Error{
             status: 400,
             code: "VALIDATION_ERROR",
             message: "Invalid query parameters",
             details: [%{field: "page_size", issue: "Too big"}],
             request_id: "0c6f3f0e",
             body: %{timestamp: "2026-01-27T15:30:00.000Z"}
           } = error(@body, :atoms)
  end

  test "reads a response decoded with string keys" do
    assert error(@body, :strings) == %Error{
             status: 400,
             code: "VALIDATION_ERROR",
             message: "Invalid query parameters",
             details: @body["details"],
             request_id: "0c6f3f0e",
             body: @body
           }
  end

  test "keeps a body that is not JSON" do
    Req.Test.stub(__MODULE__, &Plug.Conn.send_resp(&1, 502, "Bad gateway"))
    client = Granola.new(api_key: "grn_test", plug: {Req.Test, __MODULE__})

    assert Granola.Notes.list(client) == {:error, %Error{status: 502, body: "Bad gateway"}}
  end

  describe "message/1" do
    test "describes the problem" do
      assert Exception.message(error(@body, :atoms)) ==
               "Granola API returned 400 VALIDATION_ERROR: Invalid query parameters, " <>
                 "request ID 0c6f3f0e"
    end

    test "leaves out what the response did not include" do
      assert Exception.message(%Error{status: 502}) == "Granola API returned 502"
    end
  end
end
