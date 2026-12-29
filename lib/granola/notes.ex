defmodule Granola.Notes do
  @moduledoc """
  Functions for interacting with Granola notes.
  """

  alias Granola.Client
  alias Granola.ID
  alias Granola.Paginator
  alias Granola.Params

  @list_params [
    :created_before,
    :created_after,
    :updated_after,
    :folder_id,
    :space_id,
    :cursor,
    :page_size
  ]

  @doc """
  Lists notes for the authenticated workspace.

  ## Options

    * `:created_before` - Return notes created before this date (`Date` or `DateTime`)
    * `:created_after` - Return notes created after this date (`Date` or `DateTime`)
    * `:updated_after` - Return notes updated after this date (`Date` or `DateTime`)
    * `:folder_id` - Return notes in this folder and its child folders
      (`"fol_..."`, from `Granola.Folders.list/2`)
    * `:space_id` - Return notes in this space (`"spa_..."`)
    * `:cursor` - Pagination cursor from a previous response
    * `:page_size` - Number of results per page (1–30, default 10)

  A `DateTime` in any time zone is converted to UTC. A `NaiveDateTime` raises
  `ArgumentError`, because it has no time zone.

  ## Examples

      iex> client = Granola.new(api_key: "grn_xxx")
      iex> Granola.Notes.list(client, page_size: 5)
      {:ok, %{notes: [...], hasMore: false, cursor: nil}}

  """
  @spec list(Client.t(), keyword()) :: {:ok, map()} | {:error, term()}
  def list(%Client{req: req}, opts \\ []) do
    params = Params.build(opts, @list_params)

    case Req.get(req, url: "/notes", params: params) do
      {:ok, %{status: 200, body: body}} -> {:ok, body}
      {:ok, %{status: status, body: body}} -> {:error, {status, body}}
      {:error, reason} -> {:error, reason}
    end
  end

  @doc """
  Fetches a single note by ID.

  Raises `ArgumentError` if the ID is empty.

  ## Options

    * `:include` - Set to `:transcript` to include the full meeting transcript.
      A transcript that is too long returns a `413` error; read it with
      `Granola.Transcripts.stream/3` instead.

  ## Examples

      iex> client = Granola.new(api_key: "grn_xxx")
      iex> Granola.Notes.get(client, "not_1d3tmYTlCICgjy")
      {:ok, %{id: "not_1d3tmYTlCICgjy", title: "...", ...}}

      iex> Granola.Notes.get(client, "not_1d3tmYTlCICgjy", include: :transcript)
      {:ok, %{id: "not_1d3tmYTlCICgjy", transcript: [...], ...}}

  """
  @spec get(Client.t(), String.t(), keyword()) :: {:ok, map()} | {:error, term()}
  def get(%Client{req: req}, note_id, opts \\ []) do
    params = opts |> Params.build([:include]) |> Keyword.reject(fn {_, value} -> value == nil end)

    case Req.get(req, url: "/notes/#{ID.encode!(note_id)}", params: params) do
      {:ok, %{status: 200, body: body}} -> {:ok, body}
      {:ok, %{status: status, body: body}} -> {:error, {status, body}}
      {:error, reason} -> {:error, reason}
    end
  end

  @doc """
  Returns a `Stream` that lazily pages through all notes matching the given filters.

  Accepts the same options as `list/2`, except `:cursor`. `:page_size` sets how
  many notes each request fetches. Pass `30`, the maximum, to make fewer requests
  when reading many notes.

  ## Examples

      iex> client = Granola.new(api_key: "grn_xxx")
      iex> Granola.Notes.stream(client) |> Enum.take(3)
      [%{id: "not_...", ...}, ...]

  """
  @spec stream(Client.t(), keyword()) :: Enumerable.t()
  def stream(%Client{} = client, opts \\ []) do
    base_opts = opts |> Keyword.delete(:cursor) |> Params.build(@list_params)

    Paginator.stream(:notes, fn page_opts ->
      list(client, Keyword.merge(base_opts, page_opts))
    end)
  end
end
