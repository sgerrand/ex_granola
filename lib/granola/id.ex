defmodule Granola.ID do
  @moduledoc false

  # Makes a resource ID safe to put in a URL path, so an ID holding `/` or `?`
  # cannot change which endpoint a request goes to.

  @doc """
  Percent-encodes `id` as a single path segment.

  Raises `ArgumentError` for `""`, `"."` and `".."`. An empty ID would call the
  list endpoint, and dots cannot be escaped, so a server or proxy may resolve
  them to a different path.
  """
  @spec encode!(String.t()) :: String.t()
  def encode!(id) when is_binary(id) and id not in ["", ".", ".."] do
    URI.encode(id, &URI.char_unreserved?/1)
  end

  def encode!(id) do
    raise ArgumentError, "expected a resource ID, got: #{inspect(id)}"
  end
end
