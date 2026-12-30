defmodule Granola.SearchTest do
  use ExUnit.Case, async: true

  import ExUnit.CaptureLog

  alias Granola.Search

  setup do
    %{client: Granola.new(api_key: "grn_test_key", plug: {Req.Test, __MODULE__})}
  end

  defp fixture(name) do
    [__DIR__, "../support/fixtures", name] |> Path.join() |> File.read!() |> Jason.decode!()
  end

  # Answers every request with `response` and sends the request to the test.
  defp stub(response) do
    test_pid = self()

    Req.Test.stub(__MODULE__, fn conn ->
      {:ok, body, conn} = Plug.Conn.read_body(conn)
      send(test_pid, {:request, conn.method, conn.request_path, Jason.decode!(body)})
      Req.Test.json(conn, response)
    end)
  end

  describe "notes/2" do
    test "sends filters as a JSON body", %{client: client} do
      stub(fixture("search_notes.json"))

      assert {:ok, %{notes: [note], completion_status: "exhausted"}} =
               Search.notes(client,
                 keywords: ["budget review", "renewal"],
                 participant: "acme.com",
                 folder_id: "fol_4y6LduVdwSKC27",
                 space_id: "spa_8kTq2mWxLp4Rz7",
                 from_date: ~D[2026-01-01],
                 to_date: ~U[2026-02-01 12:00:00Z],
                 updated_after: ~D[2026-01-02],
                 page_size: 5
               )

      assert note.meeting_at == "2026-01-27T15:30:00Z"

      assert_received {:request, "POST", "/v1/notes/search", body}

      assert body == %{
               "keywords" => ["budget review", "renewal"],
               "participant" => "acme.com",
               "folder_id" => "fol_4y6LduVdwSKC27",
               "space_id" => "spa_8kTq2mWxLp4Rz7",
               "from_date" => "2026-01-01",
               "to_date" => "2026-02-01T12:00:00Z",
               "updated_after" => "2026-01-02",
               "page_size" => 5
             }
    end

    test "sends an empty object with no filters", %{client: client} do
      stub(fixture("search_notes.json"))

      assert {:ok, _} = Search.notes(client)
      assert {:ok, _} = Search.notes(client, cursor: nil)
      assert_received {:request, _, _, first}
      assert_received {:request, _, _, second}
      assert first == %{}
      assert second == %{}
    end

    test "sends only cursor and page_size when given a cursor", %{client: client} do
      stub(fixture("search_notes.json"))

      assert {:ok, _} = Search.notes(client, keywords: ["a"], cursor: "abc", page_size: 5)
      assert_received {:request, _, _, body}
      assert body == %{"cursor" => "abc", "page_size" => 5}
    end

    test "returns error tuple on non-200", %{client: client} do
      Req.Test.stub(__MODULE__, fn conn ->
        conn |> Plug.Conn.put_status(400) |> Req.Test.json(%{code: "VALIDATION_ERROR"})
      end)

      assert {:error, %Granola.Error{status: 400, code: "VALIDATION_ERROR"}} =
               Search.notes(client, keywords: [])
    end

    test "returns error tuple on transport error", %{client: client} do
      Req.Test.stub(__MODULE__, &Req.Test.transport_error(&1, :econnrefused))
      assert {:error, %Req.TransportError{reason: :econnrefused}} = Search.notes(client)
    end
  end

  test "transcripts/2 returns passages", %{client: client} do
    stub(fixture("search_transcripts.json"))

    assert {:ok, %{notes: [%{passages: [passage]}]}} =
             Search.transcripts(client, keywords: ["pricing"], note_ids: ["not_1d3tmYTlCICgjy"])

    assert passage.matched_keywords == ["pricing"]

    assert_received {:request, "POST", "/v1/notes/transcripts/search", body}
    assert body == %{"keywords" => ["pricing"], "note_ids" => ["not_1d3tmYTlCICgjy"]}
  end

  describe "streams" do
    for {fun, path} <- [
          stream_notes: "/v1/notes/search",
          stream_transcripts: "/v1/notes/transcripts/search"
        ] do
      test "#{fun}/2 follows the cursor, past an empty page", %{client: client} do
        Req.Test.stub(__MODULE__, fn conn ->
          assert conn.request_path == unquote(path)
          {:ok, body, conn} = Plug.Conn.read_body(conn)

          page =
            case Jason.decode!(body) do
              %{"keywords" => ["a"], "page_size" => 1} = body when map_size(body) == 2 ->
                %{notes: [%{id: "not_a"}], hasMore: true, cursor: "two"}

              %{"cursor" => "two", "page_size" => 1} = body when map_size(body) == 2 ->
                %{notes: [], hasMore: true, cursor: "three"}

              %{"cursor" => "three", "page_size" => 1} = body when map_size(body) == 2 ->
                %{notes: [%{id: "not_b"}], hasMore: false, cursor: nil}
            end

          Req.Test.json(conn, page)
        end)

        opts = [keywords: ["a"], page_size: 1, cursor: "ignored"]
        notes = apply(Search, unquote(fun), [client, opts]) |> Enum.to_list()
        assert Enum.map(notes, & &1.id) == ["not_a", "not_b"]
      end
    end

    test "log a warning when the search is incomplete, with atom or string keys" do
      for keys <- [:atoms, :strings] do
        client = Granola.new(api_key: "k", keys: keys, plug: {Req.Test, __MODULE__})
        stub(%{notes: [], hasMore: false, cursor: nil, completion_status: "incomplete"})

        assert capture_log(fn -> client |> Search.stream_notes() |> Enum.to_list() end) =~
                 "Granola search stopped before finding every match"
      end
    end

    test "log nothing when the search is exhausted", %{client: client} do
      stub(fixture("search_notes.json"))

      # Other tests run at the same time and their logs are captured too, so
      # look for this warning rather than an empty log.
      refute capture_log(fn -> client |> Search.stream_notes() |> Enum.to_list() end) =~
               "Granola search stopped"
    end

    test "throw on error", %{client: client} do
      Req.Test.stub(__MODULE__, &Req.Test.transport_error(&1, :econnrefused))

      assert {:error, %Req.TransportError{}} =
               catch_throw(client |> Search.stream_notes() |> Enum.to_list())
    end
  end
end
