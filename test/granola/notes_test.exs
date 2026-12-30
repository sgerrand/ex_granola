defmodule Granola.NotesTest do
  use ExUnit.Case, async: true

  import ExUnit.CaptureLog

  setup do
    client = Granola.new(api_key: "grn_test_key", plug: {Req.Test, __MODULE__})
    %{client: client}
  end

  defp fixture(name) do
    path = Path.join([__DIR__, "../support/fixtures", name])
    File.read!(path)
  end

  describe "list/2" do
    test "returns notes on success", %{client: client} do
      Req.Test.stub(__MODULE__, fn conn ->
        Req.Test.json(conn, Jason.decode!(fixture("list_notes.json")))
      end)

      assert {:ok, result} = Granola.Notes.list(client)
      assert [note] = result.notes
      assert note.id == "not_1d3tmYTlCICgjy"
      assert note.title == "Quarterly yoghurt budget review"
      assert result.hasMore == false
      assert result.cursor == nil
    end

    test "passes query params", %{client: client} do
      Req.Test.stub(__MODULE__, fn conn ->
        assert conn.query_string =~ "page_size=5"
        assert conn.query_string =~ "created_after="
        Req.Test.json(conn, Jason.decode!(fixture("list_notes.json")))
      end)

      assert {:ok, _} = Granola.Notes.list(client, page_size: 5, created_after: ~D[2026-01-01])
    end

    test "filters by folder and space", %{client: client} do
      Req.Test.stub(__MODULE__, fn conn ->
        assert URI.decode_query(conn.query_string) == %{
                 "folder_id" => "fol_4y6LduVdwSKC27",
                 "space_id" => "spa_8kTq2mWxLp4Rz7"
               }

        Req.Test.json(conn, Jason.decode!(fixture("list_notes.json")))
      end)

      assert {:ok, _} =
               Granola.Notes.list(client,
                 folder_id: "fol_4y6LduVdwSKC27",
                 space_id: "spa_8kTq2mWxLp4Rz7"
               )
    end

    test "sends times as ISO 8601", %{client: client} do
      Req.Test.stub(__MODULE__, fn conn ->
        assert URI.decode_query(conn.query_string) == %{"created_after" => "2026-01-27T15:30:00Z"}
        Req.Test.json(conn, Jason.decode!(fixture("list_notes.json")))
      end)

      assert {:ok, _} = Granola.Notes.list(client, created_after: ~U[2026-01-27 15:30:00Z])
    end

    test "returns error tuple on non-200", %{client: client} do
      Req.Test.stub(__MODULE__, fn conn ->
        conn
        |> Plug.Conn.put_status(401)
        |> Req.Test.json(%{error: "Unauthorized - Invalid API key"})
      end)

      assert {:error, %Granola.Error{status: 401}} = Granola.Notes.list(client)
    end

    test "returns error tuple on transport error", %{client: client} do
      Req.Test.stub(__MODULE__, fn conn ->
        Req.Test.transport_error(conn, :econnrefused)
      end)

      assert {:error, %Req.TransportError{reason: :econnrefused}} = Granola.Notes.list(client)
    end
  end

  describe "get/3" do
    test "returns a note on success", %{client: client} do
      Req.Test.stub(__MODULE__, fn conn ->
        Req.Test.json(conn, Jason.decode!(fixture("get_note.json")))
      end)

      assert {:ok, note} = Granola.Notes.get(client, "not_1d3tmYTlCICgjy")
      assert note.id == "not_1d3tmYTlCICgjy"
      assert note.summary_text =~ "success"
      assert note.transcript == nil
      assert note.deleted_at == nil
      assert note.private_notes_text =~ "dairy"
      assert [%{type: "photo", url: "https://" <> _}] = note.attachments
      assert [%{space_id: "spa_8kTq2mWxLp4Rz7"}] = note.folder_membership
    end

    test "returns transcript when requested", %{client: client} do
      Req.Test.stub(__MODULE__, fn conn ->
        assert conn.query_string == "include=transcript"
        Req.Test.json(conn, Jason.decode!(fixture("get_note_with_transcript.json")))
      end)

      assert {:ok, note} = Granola.Notes.get(client, "not_1d3tmYTlCICgjy", include: :transcript)
      assert [first | _] = note.transcript
      assert first.text == "Let's get started."
      assert first.speaker.source == "microphone"
      assert first.speaker.attribution == "me"
      assert first.speaker.name == "Oat Benson"
    end

    test "sends no include param when it is nil", %{client: client} do
      Req.Test.stub(__MODULE__, fn conn ->
        assert conn.query_string == ""
        Req.Test.json(conn, Jason.decode!(fixture("get_note.json")))
      end)

      assert {:ok, _} = Granola.Notes.get(client, "not_1d3tmYTlCICgjy", include: nil)
    end

    test "escapes the note ID", %{client: client} do
      Req.Test.stub(__MODULE__, fn conn ->
        assert conn.request_path == "/v1/notes/..%2Ffolders%3Fx%3D1"
        assert conn.query_string == ""
        Req.Test.json(conn, Jason.decode!(fixture("get_note.json")))
      end)

      assert {:ok, _note} = Granola.Notes.get(client, "../folders?x=1")
    end

    test "raises on an empty note ID", %{client: client} do
      assert_raise ArgumentError, fn -> Granola.Notes.get(client, "") end
    end

    test "returns error tuple on 404", %{client: client} do
      Req.Test.stub(__MODULE__, fn conn ->
        conn
        |> Plug.Conn.put_status(404)
        |> Req.Test.json(%{error: "Not found"})
      end)

      assert {:error, %Granola.Error{status: 404}} =
               Granola.Notes.get(client, "not_1d3tmYTlCICgjy")
    end

    test "returns error tuple on transport error", %{client: client} do
      Req.Test.stub(__MODULE__, fn conn ->
        Req.Test.transport_error(conn, :econnrefused)
      end)

      assert {:error, %Req.TransportError{reason: :econnrefused}} =
               Granola.Notes.get(client, "not_1d3tmYTlCICgjy")
    end
  end

  describe "stream/2" do
    test "emits all notes across pages", %{client: client} do
      page1 = %{
        "notes" => [%{"id" => "not_aaaaaaaaaaaaaa", "object" => "note", "title" => "First"}],
        "hasMore" => true,
        "cursor" => "cursor_abc"
      }

      page2 = %{
        "notes" => [%{"id" => "not_bbbbbbbbbbbbbb", "object" => "note", "title" => "Second"}],
        "hasMore" => false,
        "cursor" => nil
      }

      Req.Test.stub(__MODULE__, fn conn ->
        if conn.query_string =~ "cursor=cursor_abc" do
          Req.Test.json(conn, page2)
        else
          Req.Test.json(conn, page1)
        end
      end)

      notes = Granola.Notes.stream(client) |> Enum.to_list()
      assert length(notes) == 2
      assert Enum.map(notes, & &1.id) == ["not_aaaaaaaaaaaaaa", "not_bbbbbbbbbbbbbb"]
    end

    test "sends page_size on every page and ignores a given cursor", %{client: client} do
      test_pid = self()

      Req.Test.stub(__MODULE__, fn conn ->
        query = URI.decode_query(conn.query_string)
        send(test_pid, {:query, query})
        more? = query["cursor"] == nil

        Req.Test.json(conn, %{
          "notes" => [],
          "hasMore" => more?,
          "cursor" => if(more?, do: "cursor_abc")
        })
      end)

      assert [] =
               client
               |> Granola.Notes.stream(page_size: 30, cursor: "ignored")
               |> Enum.to_list()

      assert_received {:query, first}
      assert_received {:query, second}
      assert first == %{"page_size" => "30"}
      assert second == %{"page_size" => "30", "cursor" => "cursor_abc"}
    end

    test "warns about an unknown option once, not on every page", %{client: client} do
      Req.Test.stub(__MODULE__, fn conn ->
        more? = not (conn.query_string =~ "cursor=")
        Req.Test.json(conn, %{notes: [], hasMore: more?, cursor: if(more?, do: "next")})
      end)

      log =
        capture_log(fn ->
          assert [] = client |> Granola.Notes.stream(created_afer: "x") |> Enum.to_list()
        end)

      assert [_before, _after] = String.split(log, "unknown options: [:created_afer]")
    end

    test "stops when hasMore is true but no cursor is returned", %{client: client} do
      Req.Test.stub(__MODULE__, fn conn ->
        Req.Test.json(conn, %{
          "notes" => [%{"id" => "not_aaaaaaaaaaaaaa", "object" => "note", "title" => "Only"}],
          "hasMore" => true,
          "cursor" => nil
        })
      end)

      assert [%{id: "not_aaaaaaaaaaaaaa"}] =
               Granola.Notes.stream(client) |> Enum.to_list()
    end

    test "raises on transport error during iteration", %{client: client} do
      Req.Test.stub(__MODULE__, fn conn ->
        Req.Test.transport_error(conn, :econnrefused)
      end)

      assert catch_throw(Granola.Notes.stream(client) |> Enum.to_list()) ==
               {:error, %Req.TransportError{reason: :econnrefused}}
    end
  end

  describe "delete/2 and delete_permanently/2" do
    for {fun, query, permanent} <- [
          {:delete, "", false},
          {:delete_permanently, "permanent=true", true}
        ] do
      test "#{fun}/2 sends the right query and returns the receipt", %{client: client} do
        Req.Test.stub(__MODULE__, fn conn ->
          assert {conn.method, conn.request_path} == {"DELETE", "/v1/notes/not_1d3tmYTlCICgjy"}
          assert conn.query_string == unquote(query)

          Req.Test.json(conn, %{
            id: "not_1d3tmYTlCICgjy",
            object: "note",
            deleted: true,
            permanent: unquote(permanent)
          })
        end)

        assert {:ok, %{deleted: true, permanent: unquote(permanent)}} =
                 apply(Granola.Notes, unquote(fun), [client, "not_1d3tmYTlCICgjy"])
      end

      test "#{fun}/2 escapes the note ID and rejects an empty one", %{client: client} do
        Req.Test.stub(__MODULE__, fn conn ->
          assert conn.request_path == "/v1/notes/a%2Fb"
          Req.Test.json(conn, %{deleted: true})
        end)

        assert {:ok, _} = apply(Granola.Notes, unquote(fun), [client, "a/b"])
        assert_raise ArgumentError, fn -> apply(Granola.Notes, unquote(fun), [client, ""]) end
      end

      test "#{fun}/2 returns error tuples", %{client: client} do
        Req.Test.stub(__MODULE__, fn conn ->
          conn |> Plug.Conn.put_status(403) |> Req.Test.json(%{code: "FORBIDDEN"})
        end)

        assert {:error, %Granola.Error{status: 403, code: "FORBIDDEN"}} =
                 apply(Granola.Notes, unquote(fun), [client, "not_a"])

        Req.Test.stub(__MODULE__, &Req.Test.transport_error(&1, :econnrefused))

        assert {:error, %Req.TransportError{}} =
                 apply(Granola.Notes, unquote(fun), [client, "not_a"])
      end
    end
  end
end
