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

  test "lookaround labels sample 3 neighbors by direction" do
    input = File.read!(Path.join(__DIR__, "sample_3.txt"))
    pcb = Solution.Pcb.from_board(input)

    assert Solution.Pcb.lookaround({1, 1}, pcb) ==
             %Solution.Pcb.Neighbours{
               left: "|",
               up: "-",
               right: "|",
               down: "-"
             }
  end

  test "build_domains assigns candidates to damaged cells and fixes known tiles" do
    input = File.read!(Path.join(__DIR__, "sample_1.txt"))

    domains =
      input
      |> Solution.Pcb.from_board()
      |> Solution.Pcb.FullReifier.build_domains()

    assert domains[{1, 1}] == ["-", "7", "F", "J", "L", "|"]
    assert domains[{2, 0}] == ["F"]
    refute Map.has_key?(domains, {0, 3})
    refute Map.has_key?(domains, {5, 3})
  end

  test "propagate_domains accepts the fixed sample 3 loop" do
    input = File.read!(Path.join(__DIR__, "sample_3.txt"))

    domains =
      input
      |> Solution.Pcb.from_board()
      |> Solution.Pcb.FullReifier.build_domains()

    assert Solution.Pcb.FullReifier.propagate_domains(domains) == {:ok, domains}
  end

  test "propagate_domains reports incompatible neighboring tiles" do
    domains = %{{0, 0} => ["F"], {0, 1} => ["F"]}

    assert {:error, {:empty_domain, _point}} =
             Solution.Pcb.FullReifier.propagate_domains(domains)
  end

  test "segments accept a loop containing every cell" do
    points = [{0, 0}, {0, 1}, {1, 0}, {1, 1}]
    segments = Solution.Pcb.FullReifier.ForcedComponents.new(points)

    segments =
      Enum.reduce(
        [
          {{0, 0}, {0, 1}},
          {{0, 1}, {1, 1}},
          {{1, 1}, {1, 0}},
          {{1, 0}, {0, 0}}
        ],
        segments,
        fn {point, neighbour}, segments ->
          assert {:ok, segments} =
                   Solution.Pcb.FullReifier.ForcedComponents.add_edge(
                     segments,
                     point,
                     neighbour
                   )

          segments
        end
      )

    assert Solution.Pcb.FullReifier.ForcedComponents.single_loop?(segments)

    assert MapSet.size(Solution.Pcb.FullReifier.ForcedComponents.endpoints(segments)) == 0
  end

  test "segments reject a loop that closes before covering every cell" do
    points = [{0, 0}, {0, 1}, {1, 0}, {1, 1}, {2, 0}]
    segments = Solution.Pcb.FullReifier.ForcedComponents.new(points)

    segments =
      Enum.reduce(
        [
          {{0, 0}, {0, 1}},
          {{0, 1}, {1, 1}},
          {{1, 1}, {1, 0}}
        ],
        segments,
        fn {point, neighbour}, segments ->
          assert {:ok, segments} =
                   Solution.Pcb.FullReifier.ForcedComponents.add_edge(
                     segments,
                     point,
                     neighbour
                   )

          segments
        end
      )

    assert Solution.Pcb.FullReifier.ForcedComponents.endpoints(segments) ==
             MapSet.new([{0, 0}, {1, 0}])

    assert {:error, :premature_loop} =
             Solution.Pcb.FullReifier.ForcedComponents.add_edge(
               segments,
               {1, 0},
               {0, 0}
             )
  end

  test "part 2 fully repairs sample 1" do
    input = File.read!(Path.join(__DIR__, "sample_1.txt"))

    expected = """
    F-7#F7
    L7|FJ|
    FJLJFJ
    L7F7L7
    FJ|L7|
    L-J#LJ
    """

    pcb =
      input
      |> Solution.Pcb.from_board()
      |> Solution.Pcb.reify(full: true)

    assert Solution.Pcb.to_board(pcb) == String.trim(expected)
    assert Solution.part2(input) == 662_985
  end

  test "part 2 fully repairs sample 2" do
    input = File.read!(Path.join(__DIR__, "sample_2.txt"))

    expected = """
    F7F-7F7F-7
    |||FJ||L7|
    ||||FJL-J|
    |LJLJF---J
    L--7#L---7
    F--JF-7F7|
    |F7#L7||||
    |||F7|LJLJ
    |||||L---7
    LJLJL----J
    """

    pcb =
      input
      |> Solution.Pcb.from_board()
      |> Solution.Pcb.reify(full: true)

    assert Solution.Pcb.to_board(pcb) == String.trim(expected)
    assert Solution.part2(input) == 2_663_193
  end

  test "part 2 score with sample 3" do
    input = File.read!(Path.join(__DIR__, "sample_3.txt"))

    assert Solution.part2(input) == 50_104
  end

  test "part 1 score with sample 2" do
    input = File.read!(Path.join(__DIR__, "sample_2.txt"))

    assert Solution.part1(input) == 1_853_455
  end

  test "part 1 score with sample 3" do
    input = File.read!(Path.join(__DIR__, "sample_3.txt"))

    assert Solution.part1(input) == 50_104
  end

  @tag :skip
  test "part 1 score with sample 1 (answer unknown)" do
    input = File.read!(Path.join(__DIR__, "sample_1.txt"))

    assert Solution.part1(input) == "TODO"
  end

  test "part 1 score with input" do
    input = File.read!(Path.join(__DIR__, "input.txt"))

    assert Solution.part1(input) == 7_983_854_902
  end

  test "part 2 score with input" do
    input = File.read!(Path.join(__DIR__, "input.txt"))

    assert Solution.part2(input) == 8_670_422_589
  end

  test "part 2 score with input2" do
    input = File.read!(Path.join(__DIR__, "input2.txt"))

    assert Solution.part2(input) == 8_736_555_205
  end
end
