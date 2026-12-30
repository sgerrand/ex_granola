defmodule Granola.TranscriptImports do
  @moduledoc """
  Functions for importing transcripts of past meetings.

  An import makes a private note from the transcript. Granola then writes its
  summary in the background, so check on it with `get/2` until `status` is
  `"completed"` or `"failed"`, and then read the note with
  `Granola.Notes.get/3`.

  Imports need a personal API key with the **Personal notes** scope. Workspace
  API keys do not work. There is also a daily limit on imports; going over it
  returns a `429` error.
  """

  alias Granola.Client
  alias Granola.ID
  alias Granola.Params

  @create_fields [
    :title,
    :meeting_started_at,
    :meeting_ended_at,
    :transcript,
    :attendees,
    :calendar_event,
    :meeting_platform,
    :transcript_type,
    :source,
    :on_duplicate
  ]

  @doc """
  Imports a transcript into a new private note.

  Pass `:source` if you may send the same transcript twice, for example when
  retrying after a network error. The second request then returns the first note
  instead of making another.

  ## Options

    * `:title` - Required. The title of the note.
    * `:meeting_started_at` - Required. When the meeting started, as a `DateTime`
      or an ISO 8601 string with a time zone.
    * `:transcript` - Required. Up to 200,000 characters of WebVTT or SRT
      subtitles, or of lines like `"Alice Smith [00:05]: Hello"`.
    * `:meeting_ended_at` - When the meeting ended. Must be after
      `:meeting_started_at`.
    * `:source` - Where the transcript came from, as
      `%{app: "otter", meeting_id: "mtg_12345"}`
    * `:on_duplicate` - What to do if Granola already has a note for this
      meeting: `"skip"` (default) returns that note, `"allow"` imports anyway
    * `:attendees` - List of up to 500 maps with an `:email` and, optionally, a
      `:name`
    * `:calendar_event` - An event in your synced calendar, as
      `%{provider: "google", calendar_id: "...", event_id: "..."}`. The provider
      can also be `"microsoft"`.
    * `:meeting_platform` - Where the meeting took place, such as `"zoom"`
    * `:transcript_type` - `"meeting"`, `"voice_memo"`, `"media"` or `"other"`

  ## Result

  `outcome` says what happened:

    * `"imported"` - A new note was made.
    * `"already_imported"` - This `:source` was imported before. `note_id` is the
      note made then.
    * `"existing_meeting"` - Granola already had a note for this meeting, so
      nothing was imported. `status` is `"skipped"`, and `note_id` is the note it
      found. Do not call `get/2` for it, as there is no import to check.

  Returns a `409` error if the note made earlier from this `:source` has been
  deleted.

  ## Examples

      iex> client = Granola.new(api_key: "grn_xxx")
      iex> Granola.TranscriptImports.create(client,
      ...>   title: "Quarterly yoghurt budget review",
      ...>   meeting_started_at: ~U[2026-10-01 09:30:00Z],
      ...>   transcript: "Alice Smith [00:05]: Let's review the roadmap.",
      ...>   source: %{app: "otter", meeting_id: "mtg_12345"}
      ...> )
      {:ok, %{note_id: "not_...", status: "generating_summary", outcome: "imported", error: nil}}

  """
  @spec create(Client.t(), keyword()) :: {:ok, map()} | {:error, term()}
  def create(%Client{req: req}, opts) do
    body = opts |> Params.build(@create_fields) |> Map.new()

    req
    |> Req.post(url: "/transcript-imports", json: body)
    |> handle_response([200, 201])
  end

  @doc """
  Checks on an import, using the `note_id` that `create/2` returned.

  `status` is one of `"queued"`, `"importing"`, `"retrying"`,
  `"generating_summary"`, `"completed"` or `"failed"`. When it is `"failed"`,
  `error` says why.

  Wait a few seconds between checks, as they count towards your rate limit.

  Raises `ArgumentError` if the ID is empty.

  ## Examples

      iex> client = Granola.new(api_key: "grn_xxx")
      iex> Granola.TranscriptImports.get(client, "not_1d3tmYTlCICgjy")
      {:ok, %{note_id: "not_1d3tmYTlCICgjy", status: "completed", error: nil}}

  """
  @spec get(Client.t(), String.t()) :: {:ok, map()} | {:error, term()}
  def get(%Client{req: req}, note_id) do
    req
    |> Req.get(url: "/transcript-imports/#{ID.encode!(note_id)}")
    |> handle_response([200])
  end

  defp handle_response({:ok, %{status: status, body: body}}, expected) do
    if status in expected, do: {:ok, body}, else: {:error, {status, body}}
  end

  defp handle_response({:error, reason}, _expected), do: {:error, reason}
end
