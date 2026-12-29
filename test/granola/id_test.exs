defmodule Granola.IDTest do
  use ExUnit.Case, async: true

  alias Granola.ID

  test "leaves Granola IDs unchanged" do
    assert ID.encode!("not_1d3tmYTlCICgjy") == "not_1d3tmYTlCICgjy"
  end

  test "escapes characters that would change the path or query" do
    assert ID.encode!("../folders?x=1#y") == "..%2Ffolders%3Fx%3D1%23y"
  end

  test "rejects values that cannot be an ID" do
    for id <- ["", ".", "..", nil] do
      assert_raise ArgumentError, ~r/expected a resource ID/, fn -> ID.encode!(id) end
    end
  end
end
