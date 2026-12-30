defmodule Granola.TranscriptsTest do
  use ExUnit.Case, async: true

  @note_id "not_1d3tmYTlCICgjy"

  setup do
    %{client: Granola.new(api_key: "grn_test_key", plug: {Req.Test, __MODULE__})}
  end

  defp fixture(name) do
    [__DIR__, "../support/fixtures", name] |> Path.join() |> File.read!() |> Jason.decode!()
  end

  describe "get/3" do
    test "returns a page of the transcript", %{client: client} do
      Req.Test.stub(__MODULE__, fn conn ->
        assert conn.request_path == "/v1/notes/#{@note_id}/transcript"
        assert conn.query_string == ""
        Req.Test.json(conn, fixture("get_transcript.json"))
      end)

      assert {:ok, %{transcript: [item], hasMore: false, cursor: nil}} =
               Granola.Transcripts.get(client, @note_id)

      assert item.text == "Let's get started."
      assert item.speaker.name == "Oat Benson"
    end

    test "passes query params", %{client: client} do
      Req.Test.stub(__MODULE__, fn conn ->
        assert URI.decode_query(conn.query_string) == %{
                 "from_time" => "2026-01-27T15:42:10Z",
                 "cursor" => "abc",
                 "page_size" => "100"
               }

        Req.Test.json(conn, fixture("get_transcript.json"))
      end)

      assert {:ok, _} =
               Granola.Transcripts.get(client, @note_id,
                 from_time: ~U[2026-01-27 15:42:10Z],
                 cursor: "abc",
                 page_size: 100
               )
    end

    test "sends a from_time string as is", %{client: client} do
      Req.Test.stub(__MODULE__, fn conn ->
        assert URI.decode_query(conn.query_string) == %{"from_time" => "2026-01-27T15:42:10Z"}
        Req.Test.json(conn, fixture("get_transcript.json"))
      end)

      assert {:ok, _} =
               Granola.Transcripts.get(client, @note_id, from_time: "2026-01-27T15:42:10Z")
    end

    test "escapes the note ID", %{client: client} do
      Req.Test.stub(__MODULE__, fn conn ->
        assert conn.request_path == "/v1/notes/a%2Fb/transcript"
        Req.Test.json(conn, fixture("get_transcript.json"))
      end)

      assert {:ok, _} = Granola.Transcripts.get(client, "a/b")
    end

    test "raises on an empty note ID", %{client: client} do
      assert_raise ArgumentError, fn -> Granola.Transcripts.get(client, "") end
    end

    test "returns error tuple on non-200", %{client: client} do
      Req.Test.stub(__MODULE__, fn conn ->
        conn |> Plug.Conn.put_status(403) |> Req.Test.json(%{code: "FORBIDDEN"})
      end)

      assert {:error, %Granola.Error{status: 403, code: "FORBIDDEN"}} =
               Granola.Transcripts.get(client, @note_id)
    end

    test "returns error tuple on transport error", %{client: client} do
      Req.Test.stub(__MODULE__, &Req.Test.transport_error(&1, :econnrefused))

      assert {:error, %Req.TransportError{reason: :econnrefused}} =
               Granola.Transcripts.get(client, @note_id)
    end
  end

  test "stream/3 emits items from every page in order", %{client: client} do
    Req.Test.stub(__MODULE__, fn conn ->
      query = URI.decode_query(conn.query_string)
      assert query["page_size"] == "1"
      assert query["from_time"] == "2026-01-27T15:42:10Z"

      case query["cursor"] do
        nil -> Req.Test.json(conn, %{transcript: [%{text: "a"}], hasMore: true, cursor: "next"})
        "next" -> Req.Test.json(conn, %{transcript: [%{text: "b"}], hasMore: false, cursor: nil})
      end
    end)

    opts = [page_size: 1, from_time: ~U[2026-01-27 15:42:10Z], cursor: "ignored"]
    items = client |> Granola.Transcripts.stream(@note_id, opts) |> Enum.to_list()
    assert Enum.map(items, & &1.text) == ["a", "b"]
  end

  describe "delete/2" do
    test "deletes only the transcript", %{client: client} do
      Req.Test.stub(__MODULE__, fn conn ->
        assert {conn.method, conn.request_path} == {"DELETE", "/v1/notes/#{@note_id}/transcript"}
        Req.Test.json(conn, %{id: @note_id, object: "note", transcript_deleted: true})
      end)

      assert {:ok, %{transcript_deleted: true}} = Granola.Transcripts.delete(client, @note_id)
    end

    test "escapes the note ID and rejects an empty one", %{client: client} do
      Req.Test.stub(__MODULE__, fn conn ->
        assert conn.request_path == "/v1/notes/a%2Fb/transcript"
        Req.Test.json(conn, %{transcript_deleted: true})
      end)

      assert {:ok, _} = Granola.Transcripts.delete(client, "a/b")
      assert_raise ArgumentError, fn -> Granola.Transcripts.delete(client, "") end
    end

    test "returns error tuples", %{client: client} do
      Req.Test.stub(__MODULE__, fn conn ->
        conn |> Plug.Conn.put_status(403) |> Req.Test.json(%{code: "FORBIDDEN"})
      end)

      assert {:error, %Granola.Error{status: 403, code: "FORBIDDEN"}} =
               Granola.Transcripts.delete(client, @note_id)

      Req.Test.stub(__MODULE__, &Req.Test.transport_error(&1, :econnrefused))
      assert {:error, %Req.TransportError{}} = Granola.Transcripts.delete(client, @note_id)
    end
  end
end
