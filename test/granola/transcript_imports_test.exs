defmodule Granola.TranscriptImportsTest do
  use ExUnit.Case, async: true

  alias Granola.TranscriptImports

  @note_id "not_1d3tmYTlCICgjy"
  @required [
    title: "Quarterly yoghurt budget review",
    meeting_started_at: ~U[2026-10-01 09:30:00Z],
    transcript: "Alice Smith [00:05]: Let's review the roadmap."
  ]

  setup do
    %{client: Granola.new(api_key: "grn_test_key", plug: {Req.Test, __MODULE__})}
  end

  defp fixture(name) do
    [__DIR__, "../support/fixtures", name] |> Path.join() |> File.read!() |> Jason.decode!()
  end

  describe "create/2" do
    test "sends every field and returns the import on 201", %{client: client} do
      Req.Test.stub(__MODULE__, fn conn ->
        assert {conn.method, conn.request_path} == {"POST", "/v1/transcript-imports"}
        {:ok, body, conn} = Plug.Conn.read_body(conn)

        assert Jason.decode!(body) == %{
                 "title" => "Quarterly yoghurt budget review",
                 "meeting_started_at" => "2026-10-01T09:30:00Z",
                 "meeting_ended_at" => "2026-10-01T10:15:00Z",
                 "transcript" => "Alice Smith [00:05]: Let's review the roadmap.",
                 "attendees" => [%{"email" => "alice@example.com", "name" => "Alice Smith"}],
                 "calendar_event" => %{
                   "provider" => "google",
                   "calendar_id" => "cal",
                   "event_id" => "evt"
                 },
                 "meeting_platform" => "zoom",
                 "transcript_type" => "meeting",
                 "source" => %{"app" => "otter", "meeting_id" => "mtg_12345"},
                 "on_duplicate" => "allow"
               }

        conn
        |> Plug.Conn.put_status(201)
        |> Req.Test.json(fixture("create_transcript_import.json"))
      end)

      opts =
        @required ++
          [
            meeting_ended_at: ~U[2026-10-01 10:15:00Z],
            attendees: [%{email: "alice@example.com", name: "Alice Smith"}],
            calendar_event: %{provider: "google", calendar_id: "cal", event_id: "evt"},
            meeting_platform: "zoom",
            transcript_type: "meeting",
            source: %{app: "otter", meeting_id: "mtg_12345"},
            on_duplicate: :allow
          ]

      assert {:ok, result} = TranscriptImports.create(client, opts)
      assert result.note_id == @note_id
      assert result.outcome == "imported"
    end

    test "returns the existing note on 200", %{client: client} do
      Req.Test.stub(__MODULE__, fn conn ->
        Req.Test.json(conn, %{
          note_id: @note_id,
          status: "skipped",
          outcome: "existing_meeting",
          error: nil,
          matched_by: "transcript"
        })
      end)

      assert {:ok, %{status: "skipped", outcome: "existing_meeting", note_id: @note_id}} =
               TranscriptImports.create(client, @required)
    end

    test "returns error tuple on 409", %{client: client} do
      Req.Test.stub(__MODULE__, fn conn ->
        conn |> Plug.Conn.put_status(409) |> Req.Test.json(%{code: "CONFLICT"})
      end)

      assert {:error, %Granola.Error{status: 409, code: "CONFLICT"}} =
               TranscriptImports.create(client, @required)
    end

    test "returns error tuple on transport error", %{client: client} do
      Req.Test.stub(__MODULE__, &Req.Test.transport_error(&1, :econnrefused))

      assert {:error, %Req.TransportError{reason: :econnrefused}} =
               TranscriptImports.create(client, @required)
    end
  end

  describe "get/2" do
    test "returns the import status", %{client: client} do
      Req.Test.stub(__MODULE__, fn conn ->
        assert {conn.method, conn.request_path} == {"GET", "/v1/transcript-imports/#{@note_id}"}
        Req.Test.json(conn, fixture("get_transcript_import.json"))
      end)

      assert {:ok, %{note_id: @note_id, status: "completed", error: nil}} =
               TranscriptImports.get(client, @note_id)
    end

    test "escapes the note ID and rejects an empty one", %{client: client} do
      Req.Test.stub(__MODULE__, fn conn ->
        assert conn.request_path == "/v1/transcript-imports/a%2Fb"
        Req.Test.json(conn, fixture("get_transcript_import.json"))
      end)

      assert {:ok, _} = TranscriptImports.get(client, "a/b")
      assert_raise ArgumentError, fn -> TranscriptImports.get(client, "") end
    end

    test "returns error tuple on 404", %{client: client} do
      Req.Test.stub(__MODULE__, fn conn ->
        conn |> Plug.Conn.put_status(404) |> Req.Test.json(%{code: "NOT_FOUND"})
      end)

      assert {:error, %Granola.Error{status: 404, code: "NOT_FOUND"}} =
               TranscriptImports.get(client, @note_id)
    end
  end
end
