defmodule Granola.ParamsTest do
  use ExUnit.Case, async: true

  import ExUnit.CaptureLog

  alias Granola.Params

  test "keeps only the allowed options and warns about the rest" do
    log =
      capture_log(fn ->
        assert Params.build([page_size: 5, nope: "secret"], [:page_size]) == [page_size: 5]
      end)

    assert log =~ "unknown options: [:nope]. Expected only: [:page_size]"
    refute log =~ "secret"
  end

  test "logs nothing when every option is allowed" do
    # Other tests run at the same time and their logs are captured too, so look
    # for this warning rather than an empty log.
    refute capture_log(fn -> Params.build([page_size: 5], [:page_size]) end) =~
             "Expected only: [:page_size]"
  end

  test "encodes a Date" do
    assert Params.build([after: ~D[2026-01-27]], [:after]) == [after: "2026-01-27"]
  end

  test "encodes a UTC DateTime as ISO 8601" do
    assert Params.build([after: ~U[2026-01-27 15:30:00Z]], [:after]) ==
             [after: "2026-01-27T15:30:00Z"]
  end

  test "converts a DateTime in another time zone to UTC" do
    sydney = %DateTime{
      year: 2026,
      month: 1,
      day: 27,
      hour: 9,
      minute: 30,
      second: 0,
      microsecond: {0, 0},
      time_zone: "Australia/Sydney",
      zone_abbr: "AEDT",
      utc_offset: 36_000,
      std_offset: 3_600
    }

    assert Params.build([after: sydney], [:after]) == [after: "2026-01-26T22:30:00Z"]
  end

  test "rejects a NaiveDateTime" do
    assert_raise ArgumentError, ~r/expected :after to be a Date or a DateTime/, fn ->
      Params.build([after: ~N[2026-01-27 15:30:00]], [:after])
    end
  end

  test "leaves strings alone" do
    assert Params.build([after: "2026-01-27"], [:after]) == [after: "2026-01-27"]
  end
end
