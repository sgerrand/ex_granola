defmodule Granola.Params do
  @moduledoc false

  # Builds query params and request bodies for the Granola API. The API takes
  # dates as `YYYY-MM-DD` and times as ISO 8601. `to_string/1`, which `Req` would
  # otherwise use, writes a space instead of a `T` and adds the time zone name.

  @doc """
  Keeps the `allowed` options and encodes any date or time values.

  Raises `ArgumentError` for any other option, as dropping a filter would return
  more than the caller asked for. The error names the options but leaves out their
  values, which may be private.

  A `DateTime` is converted to UTC. A `NaiveDateTime` has no time zone, so it
  could mean different moments to the caller and the API, and is rejected.
  """
  @spec build(keyword(), [atom()]) :: keyword()
  def build(opts, allowed) do
    {known, unknown} = Keyword.split(opts, allowed)

    if unknown != [] do
      raise ArgumentError,
            "unknown options: #{inspect(Keyword.keys(unknown))}. " <>
              "Expected only: #{inspect(allowed)}"
    end

    Enum.map(known, fn {key, value} -> {key, encode(key, value)} end)
  end

  defp encode(_key, %DateTime{} = value) do
    value |> DateTime.shift_zone!("Etc/UTC") |> DateTime.to_iso8601()
  end

  defp encode(_key, %Date{} = value), do: Date.to_iso8601(value)

  defp encode(key, %NaiveDateTime{} = value) do
    raise ArgumentError,
          "expected #{inspect(key)} to be a Date or a DateTime, got: #{inspect(value)}. " <>
            "Use DateTime.from_naive!/2 to give it a time zone"
  end

  defp encode(_key, value), do: value
end
