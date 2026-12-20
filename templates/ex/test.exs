ExUnit.start()

Code.require_file("solution.exs", __DIR__)

defmodule SolutionTest do
  use ExUnit.Case, async: true

  test "input.txt exists" do
    assert File.regular?(Path.join(__DIR__, "input.txt")),
           "Missing puzzle input: input.txt"
  end

  test "part 1 with its sample" do
    input = File.read!(Path.join(__DIR__, "sample_part1.txt"))

    assert Solution.part1(input) == 8
  end

  test "part 2 with its sample" do
    input = File.read!(Path.join(__DIR__, "sample_part2.txt"))

    assert Solution.part2(input) == 3
  end

  @tag :skip
  test "part 1 with input" do
    input = File.read!(Path.join(__DIR__, "input.txt"))

    assert Solution.part1(input) == "TODO"
  end

  @tag :skip
  test "part 2 with input" do
    input = File.read!(Path.join(__DIR__, "input.txt"))

    assert Solution.part2(input) == "TODO"
  end
end
