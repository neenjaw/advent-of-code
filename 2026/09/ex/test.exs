ExUnit.start()

Code.require_file("solution.exs", __DIR__)

defmodule SolutionTest do
  use ExUnit.Case, async: false

  test "input.txt exists" do
    assert File.regular?(Path.join(__DIR__, "input.txt")),
           "Missing puzzle input: input.txt"
  end

  test "part 1 reifies sample 1" do
    board = File.read!(Path.join(__DIR__, "sample_1.txt"))

    expected = """
    F-7#F7
    L.....
    F..JF.
    L..7..
    F.....
    L-J#LJ
    """

    assert board
           |> Solution.Pcb.from_board()
           |> Solution.Pcb.reify()
           |> Solution.Pcb.to_board() == String.trim(expected)
  end

  test "part 1 reifies sample 2" do
    board = File.read!(Path.join(__DIR__, "sample_2.txt"))

    expected = """
    F7F-.....7
    |||F..|L..
    ..||FJL-..
    ...LJF-..J
    L..7#L..-7
    F..JF-.F7|
    |F7#L..|||
    |||F...JLJ
    ||||..---7
    LJLJL----J
    """

    assert board
           |> Solution.Pcb.from_board()
           |> Solution.Pcb.reify()
           |> Solution.Pcb.to_board() == String.trim(expected)
  end

  test "part 1 reifies sample 3" do
    board = File.read!(Path.join(__DIR__, "sample_3.txt"))

    expected = """
    F-7
    |#|
    L-J
    """

    assert board
           |> Solution.Pcb.from_board()
           |> Solution.Pcb.reify()
           |> Solution.Pcb.to_board() == String.trim(expected)
  end

  test "from_board parses sample 3" do
    board = File.read!(Path.join(__DIR__, "sample_3.txt"))

    expected = %{
      {0, 0} => "F",
      {0, 1} => "-",
      {0, 2} => "7",
      {1, 0} => "|",
      {1, 1} => "#",
      {1, 2} => "|",
      {2, 0} => "L",
      {2, 1} => "-",
      {2, 2} => "J"
    }

    assert Solution.Pcb.from_board(board) == expected
  end

  test "part 1 with sample 2" do
    input = File.read!(Path.join(__DIR__, "sample_2.txt"))

    assert input
           |> Solution.Pcb.from_board()
           |> Solution.Pcb.reify()
           |> Solution.Pcb.score() == 1_853_455
  end

  test "part 2 with sample 3" do
    input = File.read!(Path.join(__DIR__, "sample_3.txt"))

    assert input
           |> Solution.Pcb.from_board()
           |> Solution.Pcb.reify()
           |> Solution.Pcb.score() == 50_104
  end

  test "part 1 with input" do
    input = File.read!(Path.join(__DIR__, "input.txt"))

    assert input
           |> Solution.Pcb.from_board()
           |> Solution.Pcb.reify()
           |> Solution.Pcb.score() == 50_104
  end

  @tag :skip
  test "part 2 with sample 1 (answer unknown)" do
    input = File.read!(Path.join(__DIR__, "sample_1.txt"))

    assert Solution.part2(input) == "TODO"
  end

  @tag :skip
  test "part 2 with input" do
    input = File.read!(Path.join(__DIR__, "input.txt"))

    assert Solution.part2(input) == "TODO"
  end
end
