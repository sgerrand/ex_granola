defmodule Granola.Error do
  @moduledoc """
  An error response from the Granola API.

  Every function that calls the API returns one of these inside `{:error, _}`
  when Granola answers with an error. The stream functions raise it instead,
  because a stream has no other way to report one.

  If no answer came back at all, such as when the network is down, the error is
  the exception from `Req`, usually `Req.TransportError`.

  ## Fields

    * `:status` - The HTTP status, such as `404`
    * `:code` - What went wrong, as a string such as `"NOTE_NOT_FOUND"`. See the
      [list of codes](https://docs.granola.ai/introduction#errors).
    * `:message` - Granola's description of the problem
    * `:details` - A list with each problem found, on some errors such as
      `"VALIDATION_ERROR"`
    * `:request_id` - Quote this if you contact Granola support
    * `:body` - The whole response body

  All but `:status` and `:body` are `nil` if the response did not include them.
  This can happen when a proxy between you and Granola sends the error.

  ## Examples

      case Granola.Notes.get(client, id) do
        {:ok, note} -> note
        {:error, %Granola.Error{status: 404}} -> nil
        {:error, error} -> raise error
      end

  """

  defexception [:status, :code, :message, :details, :request_id, :body]

  @type t :: %__MODULE__{
          status: pos_integer(),
          code: String.t() | nil,
          message: String.t() | nil,
          details: [map()] | nil,
          request_id: String.t() | nil,
          body: term()
        }

  @doc false
  @spec new(pos_integer(), term()) :: t()
  def new(status, body) do
    %__MODULE__{
      status: status,
      code: get(body, :code),
      message: get(body, :message),
      details: get(body, :details),
      request_id: get(body, :requestId),
      body: body
    }
  end

  @impl true
  def message(%__MODULE__{} = error) do
    ["Granola API returned #{error.status}", error.code]
    |> Enum.reject(&is_nil/1)
    |> Enum.join(" ")
    |> append(": ", error.message)
    |> append(", request ID ", error.request_id)
  end

  defp append(text, _separator, nil), do: text
  defp append(text, separator, value), do: "#{text}#{separator}#{value}"

  # The client decodes keys as atoms or strings, depending on its `:keys`.
  defp get(%{} = body, key), do: Map.get(body, key) || Map.get(body, Atom.to_string(key))
  defp get(_body, _key), do: nil
end
