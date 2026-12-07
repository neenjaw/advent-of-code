ExUnit.start()

Code.require_file("solution.exs", __DIR__)

defmodule SolutionTest do
  use ExUnit.Case, async: true

  test "part 1 with its sample" do
    input = File.read!(Path.join(__DIR__, "sample_part1.txt"))

    assert Solution.part1(input) == 4268
  end

  test "part 2 with its sample" do
    input = File.read!(Path.join(__DIR__, "sample_part1.txt"))

    assert Solution.part2(input) == 35_332_647
  end

  test "rejects unknown operation tokens" do
    assert_raise ArgumentError, ~r/Unknown operation/, fn ->
      Solution.part1("unknown")
    end
  end
end
