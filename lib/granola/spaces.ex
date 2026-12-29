defmodule Granola.Spaces do
  @moduledoc """
  Functions for interacting with Granola spaces.

  A folder's `:space_id` is the ID of one of these spaces.
  """

  alias Granola.Client
  alias Granola.Paginator
  alias Granola.Params

  @params [:cursor, :page_size]

  @doc """
  Lists spaces the API key can access, ordered by name.

  ## Options

    * `:cursor` - Pagination cursor from a previous response
    * `:page_size` - Number of results per page (1-30, default 10)

  ## Examples

      iex> client = Granola.new(api_key: "grn_xxx")
      iex> Granola.Spaces.list(client)
      {:ok, %{spaces: [%{id: "spa_...", name: "Product team", ...}], hasMore: false, cursor: nil}}

  """
  @spec list(Client.t(), keyword()) :: {:ok, map()} | {:error, term()}
  def list(%Client{req: req}, opts \\ []) do
    case Req.get(req, url: "/spaces", params: Params.build(opts, @params)) do
      {:ok, %{status: 200, body: body}} -> {:ok, body}
      {:ok, %{status: status, body: body}} -> {:error, {status, body}}
      {:error, reason} -> {:error, reason}
    end
  end

  @doc """
  Returns a `Stream` that lazily pages through all spaces.

  Accepts the same options as `list/2`, except `:cursor`.

  ## Examples

      iex> client = Granola.new(api_key: "grn_xxx")
      iex> Granola.Spaces.stream(client) |> Enum.map(& &1.name)
      ["Product team", ...]

  """
  @spec stream(Client.t(), keyword()) :: Enumerable.t()
  def stream(%Client{} = client, opts \\ []) do
    base_opts = opts |> Keyword.delete(:cursor) |> Params.build(@params)

    Paginator.stream(:spaces, fn page_opts ->
      list(client, Keyword.merge(base_opts, page_opts))
    end)
  end
end
