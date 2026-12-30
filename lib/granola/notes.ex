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

  @doc """
  Moves a note to the trash.

  Granola deletes notes in the trash for good after a set time. To delete a note
  straight away, use `delete_permanently/2`.

  The API key needs the **Delete notes and transcripts** permission, which is off
  unless chosen when the key is made. A personal API key can only delete notes
  its owner created. Deleting a note that is already in the trash succeeds.

  Raises `ArgumentError` if the ID is empty.

  ## Examples

      iex> client = Granola.new(api_key: "grn_xxx")
      iex> Granola.Notes.delete(client, "not_1d3tmYTlCICgjy")
      {:ok, %{id: "not_1d3tmYTlCICgjy", object: "note", deleted: true, permanent: false}}

  """
  @spec delete(Client.t(), String.t()) :: {:ok, map()} | {:error, term()}
  def delete(%Client{} = client, note_id), do: delete_note(client, note_id, [])

  @doc """
  Deletes a note for good, along with its transcript and attachments.

  > #### This cannot be undone {: .warning}
  >
  > The note does not go to the trash. Use `delete/2` if you may want it back.

  Needs the same permission as `delete/2`. Returns a `409` error if someone
  restored the note while it was being deleted; try again.

  Raises `ArgumentError` if the ID is empty.

  ## Examples

      iex> client = Granola.new(api_key: "grn_xxx")
      iex> Granola.Notes.delete_permanently(client, "not_1d3tmYTlCICgjy")
      {:ok, %{id: "not_1d3tmYTlCICgjy", object: "note", deleted: true, permanent: true}}

  """
  @spec delete_permanently(Client.t(), String.t()) :: {:ok, map()} | {:error, term()}
  def delete_permanently(%Client{} = client, note_id),
    do: delete_note(client, note_id, permanent: true)

  defp delete_note(%Client{req: req}, note_id, params) do
    case Req.delete(req, url: "/notes/#{ID.encode!(note_id)}", params: params) do
      {:ok, %{status: 200, body: body}} -> {:ok, body}
      {:ok, %{status: status, body: body}} -> {:error, {status, body}}
      {:error, reason} -> {:error, reason}
    end
  end
end
