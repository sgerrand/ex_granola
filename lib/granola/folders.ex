defmodule Granola.Folders do
  @moduledoc """
  Functions for interacting with Granola folders.

  Folder IDs from here can be passed as `:folder_ids` to
  `Granola.WebhookEndpoints.create/2` to limit which notes trigger events.
  """

  alias Granola.Client
  alias Granola.Paginator
  alias Granola.Params

  @params [:cursor, :page_size]

  @doc """
  Lists folders visible to the authenticated API key.

  ## Options

    * `:cursor` - Pagination cursor from a previous response
    * `:page_size` - Number of results per page (1-30, default 10)

  ## Examples

      iex> client = Granola.new(api_key: "grn_xxx")
      iex> Granola.Folders.list(client)
      {:ok, %{folders: [...], hasMore: false, cursor: nil}}

  """
  @spec list(Client.t(), keyword()) :: {:ok, map()} | {:error, term()}
  def list(%Client{req: req}, opts \\ []) do
    params = Params.build(opts, @params)

    case Req.get(req, url: "/folders", params: params) do
      {:ok, %{status: 200, body: body}} -> {:ok, body}
      {:ok, %{status: status, body: body}} -> {:error, {status, body}}
      {:error, reason} -> {:error, reason}
    end
  end

  @doc """
  Returns a `Stream` that lazily pages through all folders.

  Accepts the same options as `list/2`, except `:cursor`. `:page_size` sets how
  many folders each request fetches. Pass `30`, the maximum, to make fewer requests
  when reading many folders.

  ## Examples

      iex> client = Granola.new(api_key: "grn_xxx")
      iex> Granola.Folders.stream(client) |> Enum.map(& &1.name)
      ["Top secret recipes", ...]

  """
  @spec stream(Client.t(), keyword()) :: Enumerable.t()
  def stream(%Client{} = client, opts \\ []) do
    base_opts = opts |> Keyword.delete(:cursor) |> Params.build(@params)

    Paginator.stream(:folders, fn page_opts ->
      list(client, Keyword.merge(base_opts, page_opts))
    end)
  end
end
