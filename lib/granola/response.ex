defmodule Granola.Response do
  @moduledoc false

  # Turns the result of a `Req` call into what the public functions return.

  alias Granola.Error

  @doc """
  Returns the body if the status is one of `expected`, or an exception if not.
  """
  @spec handle({:ok, Req.Response.t()} | {:error, Exception.t()}, [pos_integer()]) ::
          {:ok, term()} | {:error, Exception.t()}
  def handle(result, expected \\ [200])

  def handle({:ok, %{status: status, body: body}}, expected) do
    if status in expected, do: {:ok, body}, else: {:error, Error.new(status, body)}
  end

  def handle({:error, exception}, _expected), do: {:error, exception}
end
