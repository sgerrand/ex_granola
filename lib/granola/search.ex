defmodule Granola.Search do
  @moduledoc """
  Functions for searching notes and transcripts by keyword.

    * `notes/2` searches titles and summaries
    * `transcripts/2` searches the words spoken in meetings

  A note can only be found once its summary has been generated, so recent
  meetings can be missing. Use `Granola.Notes.list/2` for a complete list.

  ## Keywords

  A note needs to match only one entry in `:keywords`. An entry matches when all
  of its words are found, in any order. `["budget review", "renewal"]` finds
  notes with both "budget" and "review", or with "renewal". In transcripts the
  words must be said close together.

  ## Reading pages

    * Keep going while `hasMore` is true. A page can hold fewer notes than
      `:page_size`, or none, and still have more after it.
    * A cursor lasts 15 minutes and only works with the API key that made it.
    * On the last page, check `completion_status`. `"exhausted"` means there are
      no more matches. `"incomplete"` means the search stopped early, after
      looking at 10,000 notes, so narrow it and search again.

  The stream functions follow the pages for you and log a warning if the search
  was incomplete.
  """

  alias Granola.Client
  alias Granola.Paginator
  alias Granola.Params

  require Logger

  @page_params [:cursor, :page_size]
  @notes_params [
    :keywords,
    :participant,
    :folder_id,
    :space_id,
    :from_date,
    :to_date,
    :updated_after | @page_params
  ]
  @transcripts_params [
    :keywords,
    :note_ids,
    :participant,
    :from_date,
    :to_date | @page_params
  ]

  @doc """
  Searches note titles and summaries. Private notes are not searched.

  With no filters, returns notes newest first.

  ## Options

    * `:keywords` - List of up to 20 entries to look for. See the module docs.
    * `:participant` - Only meetings with this person or company on the calendar
      invite: a name, email, company or domain
    * `:folder_id` - Only notes in this folder and its child folders
    * `:space_id` - Only notes in this space and its folders
    * `:from_date` - Only meetings that started at or after this `Date` or
      `DateTime`
    * `:to_date` - Only meetings that started at or before this `Date` or
      `DateTime`. A `Date` means the start of that day in UTC, so meetings later
      that day are left out.
    * `:updated_after` - Only notes changed after this `Date` or `DateTime`
    * `:page_size` - Number of results per page (1-30, default 10)
    * `:cursor` - Pagination cursor from a previous response. The cursor already
      holds the filters, so only `:cursor` and `:page_size` are sent.

  ## Examples

      iex> client = Granola.new(api_key: "grn_xxx")
      iex> Granola.Search.notes(client, keywords: ["budget review"], participant: "acme.com")
      {:ok, %{notes: [...], hasMore: false, cursor: nil, completion_status: "exhausted"}}

  """
  @spec notes(Client.t(), keyword()) :: {:ok, map()} | {:error, term()}
  def notes(%Client{} = client, opts \\ []) do
    search(client, "/notes/search", Params.build(opts, @notes_params))
  end

  @doc """
  Searches the words spoken in meetings.

  Each note in the result has `passages`: up to two short excerpts. To read on
  from an excerpt, pass its `start_time` to `Granola.Transcripts.stream/3`:

      Granola.Transcripts.stream(client, note.id, from_time: passage.start_time)

  `start_time` is `nil` when the time is not known. Leave out `:from_time` then,
  to read from the beginning.

  Returns a `403` error if a workspace admin has turned off transcript access
  over the API.

  ## Options

    * `:keywords` - List of up to 20 entries to look for. Required unless
      `:cursor` is set. Other spellings and words with the same meaning are not
      matched, so add them as separate entries. See the module docs.
    * `:note_ids` - Only search these notes (up to 100 IDs)
    * `:participant` - Only meetings with this person or company on the calendar
      invite, or named as a speaker
    * `:from_date`, `:to_date`, `:page_size`, `:cursor` - See `notes/2`

  ## Examples

      iex> client = Granola.new(api_key: "grn_xxx")
      iex> Granola.Search.transcripts(client, keywords: ["pricing", "price increase"])
      {:ok, %{notes: [%{passages: [%{text: "...", ...}], ...}], hasMore: false, ...}}

  """
  @spec transcripts(Client.t(), keyword()) :: {:ok, map()} | {:error, term()}
  def transcripts(%Client{} = client, opts) do
    search(client, "/notes/transcripts/search", Params.build(opts, @transcripts_params))
  end

  @doc """
  Returns a `Stream` of all notes found by `notes/2`.

  Accepts the same options, except `:cursor`.

  ## Examples

      iex> client = Granola.new(api_key: "grn_xxx")
      iex> Granola.Search.stream_notes(client, keywords: ["renewal"]) |> Enum.map(& &1.title)
      ["Acme renewal", ...]

  """
  @spec stream_notes(Client.t(), keyword()) :: Enumerable.t()
  def stream_notes(%Client{} = client, opts \\ []) do
    stream(opts, @notes_params, &notes(client, &1))
  end

  @doc """
  Returns a `Stream` of all notes found by `transcripts/2`.

  Accepts the same options, except `:cursor`.

  ## Examples

      iex> client = Granola.new(api_key: "grn_xxx")
      iex> Granola.Search.stream_transcripts(client, keywords: ["pricing"]) |> Enum.take(3)
      [%{id: "not_...", passages: [...], ...}, ...]

  """
  @spec stream_transcripts(Client.t(), keyword()) :: Enumerable.t()
  def stream_transcripts(%Client{} = client, opts) do
    stream(opts, @transcripts_params, &transcripts(client, &1))
  end

  defp search(%Client{req: req}, url, params) do
    case Req.post(req, url: url, json: body(params)) do
      {:ok, %{status: 200, body: body}} -> {:ok, body}
      {:ok, %{status: status, body: body}} -> {:error, {status, body}}
      {:error, reason} -> {:error, reason}
    end
  end

  defp body(params) do
    if params[:cursor],
      do: params |> Keyword.take(@page_params) |> Map.new(),
      else: params |> Keyword.delete(:cursor) |> Map.new()
  end

  defp stream(opts, allowed, fetch) do
    base_opts = opts |> Keyword.delete(:cursor) |> Params.build(allowed)

    Paginator.stream(:notes, fn page_opts ->
      with {:ok, page} <- fetch.(Keyword.merge(base_opts, page_opts)) do
        warn_if_incomplete(page)
        {:ok, page}
      end
    end)
  end

  # A stream only emits notes, so this is the caller's one sign that some
  # matches may be missing.
  defp warn_if_incomplete(page) do
    if "incomplete" in [page[:completion_status], page["completion_status"]] do
      Logger.warning(
        "Granola search stopped before finding every match. Narrow the search and try again"
      )
    end
  end
end
