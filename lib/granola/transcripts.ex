defmodule Granola.Transcripts do
  @moduledoc """
  Functions for reading meeting transcripts in pages.

  `Granola.Notes.get/3` can return a transcript along with its note, but gives a
  `413` error with the code `TRANSCRIPT_TOO_LARGE` when the transcript is too
  long. The functions here work for a transcript of any length.

  They return a `403` error if a workspace admin has turned off transcript
  access over the API.
  """

  alias Granola.Client
  alias Granola.ID
  alias Granola.Paginator
  alias Granola.Params

  @params [:from_time, :cursor, :page_size]

  @doc """
  Fetches one page of a note's transcript.

  Raises `ArgumentError` if the ID is empty.

  ## Options

    * `:from_time` - Start at the first item that ends after this time. Takes a
      `DateTime` or an ISO 8601 string in UTC, such as the `start_time` of a
      passage from `Granola.Search.transcripts/2`. Only affects the first page:
      the API ignores it when `:cursor` is set. A recording with no timings
      always starts from the beginning.
    * `:cursor` - Pagination cursor from a previous response
    * `:page_size` - Number of items per page (1-100, default 50)

  ## Examples

      iex> client = Granola.new(api_key: "grn_xxx")
      iex> Granola.Transcripts.get(client, "not_1d3tmYTlCICgjy")
      {:ok, %{transcript: [%{speaker: %{...}, text: "...", ...}], hasMore: true, cursor: "eyJ..."}}

  """
  @spec get(Client.t(), String.t(), keyword()) :: {:ok, map()} | {:error, term()}
  def get(%Client{req: req}, note_id, opts \\ []) do
    url = "/notes/#{ID.encode!(note_id)}/transcript"

    case Req.get(req, url: url, params: Params.build(opts, @params)) do
      {:ok, %{status: 200, body: body}} -> {:ok, body}
      {:ok, %{status: status, body: body}} -> {:error, {status, body}}
      {:error, reason} -> {:error, reason}
    end
  end

  @doc """
  Returns a `Stream` that lazily pages through a note's transcript items.

  Accepts the same options as `get/3`, except `:cursor`. Pass `page_size: 100`,
  the maximum, to make fewer requests when reading a long transcript.

  ## Examples

      iex> client = Granola.new(api_key: "grn_xxx")
      iex> Granola.Transcripts.stream(client, "not_1d3tmYTlCICgjy") |> Enum.map(& &1.text)
      ["Let's get started.", ...]

  """
  @spec stream(Client.t(), String.t(), keyword()) :: Enumerable.t()
  def stream(%Client{} = client, note_id, opts \\ []) do
    base_opts = opts |> Keyword.delete(:cursor) |> Params.build(@params)

    Paginator.stream(:transcript, fn page_opts ->
      get(client, note_id, Keyword.merge(base_opts, page_opts))
    end)
  end
end
