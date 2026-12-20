defmodule Solution do
  @moduledoc """
  Puzzle logic for this day. Functions receive the raw input text.
  """

  def part1(input) do
    input
    |> lines()
    |> Enum.reduce(0, fn line, total -> total + String.length(line) end)
  end

  def part2(input) do
    input
    |> lines()
    |> length()
  end

  defp lines(input), do: String.split(input, "\n", trim: true)
end

defmodule Solution.Pcb do
  def from_board(board) do
    board
    |> String.split(~r/\n/, trim: true)
    |> Enum.with_index()
    |> Enum.flat_map(fn {line, y} ->
      line
      |> String.graphemes()
      |> Enum.with_index()
      |> Enum.map(fn {c, x} -> {{y, x}, c} end)
    end)
    |> Enum.into(%{})
  end

  def to_board(pcb) do
    {min_y, max_y} =
      pcb
      |> Stream.map(fn {{y, _}, _} -> y end)
      |> Enum.min_max()

    {min_x, max_x} =
      pcb
      |> Stream.map(fn {{_, x}, _} -> x end)
      |> Enum.min_max()

    min_y..max_y
    |> Enum.map(fn y ->
      min_x..max_x
      |> Enum.map(fn x -> Map.get(pcb, {y, x}, ".") end)
      |> Enum.join()
    end)
    |> Enum.join("\n")
  end

  def reify(pcb) do
    pcb
    |> add_corners()
    |> deduce()
  end

  def score(pcb) do
    Enum.sum_by(pcb, fn {{y, x}, c} ->
      time =
        case c do
          "|" -> 2
          "-" -> 3
          "F" -> 5
          "7" -> 7
          "L" -> 11
          "J" -> 13
          _ -> 0
        end

      factor = 1 + y + x * 1000

      time * factor
    end)
  end

  def add_corners(pcb) do
    Enum.map(pcb, fn {p, c} = kv ->
      case c do
        "." ->
          adjacent_obstructions =
            p |> lookaround(pcb) |> Enum.map(&elem(&1, 1))

          case adjacent_obstructions do
            ["#", "#", _, _] ->
              {p, "F"}

            [_, "#", "#", _] ->
              {p, "7"}

            [_, _, "#", "#"] ->
              {p, "J"}

            ["#", _, _, "#"] ->
              {p, "L"}

            _ ->
              kv
          end

        _ ->
          kv
      end
    end)
    |> Enum.into(%{})
  end

  def deduce(pcb) do
    queue = get_pcb_queue(pcb)
    do_deduce(pcb, queue)
  end

  def do_deduce(pcb, queue) do
    cond do
      done_deduction?(pcb, queue) ->
        pcb

      true ->
        next_args = step_deduction(pcb, queue)
        apply(&do_deduce/2, next_args)
    end
  end

  def done_deduction?(_pcb, queue) do
    queue == []
  end

  def step_deduction(pcb, [{p, c} = _head | queue]) do
    case c do
      "." ->
        neighbours =
          lookaround(p, pcb)

        connection =
          infer_connection(neighbours)

        case connection do
          "." ->
            [pcb, queue]

          _ ->
            pcb =
              %{pcb | p => connection}

            queue =
              queue ++ neighbours

            [pcb, queue]
        end

      _ ->
        [pcb, queue]
    end
  end

  def infer_connection(neighbours) do
    [left, up, right, down] = Enum.map(neighbours, fn {_coordinate, char} -> char end)

    statuses =
      Enum.zip(
        [:left, :up, :right, :down],
        [~w(- F L), ~w(| F 7), ~w(- J 7), ~w(| J L)]
      )
      |> Enum.zip([left, up, right, down])
      |> Enum.map(fn {{direction, connecting_neighbours}, character} ->
        status =
          cond do
            character == "." -> :unknown
            character in connecting_neighbours -> :open
            true -> :closed
          end

        {direction, status}
      end)

    candidates = [
      {"|", [:up, :down]},
      {"-", [:left, :right]},
      {"L", [:up, :right]},
      {"J", [:up, :left]},
      {"7", [:left, :down]},
      {"F", [:right, :down]}
    ]

    matches =
      Enum.filter(candidates, fn {_character, openings} ->
        Enum.all?(statuses, fn {direction, status} ->
          case status do
            :unknown -> true
            :open -> direction in openings
            :closed -> direction not in openings
          end
        end)
      end)

    case matches do
      [{character, _openings}] -> character
      _ -> "."
    end
  end

  def get_pcb_queue(pcb) do
    pcb
    |> Enum.filter(fn {_point, c} -> c != "." end)
    |> Enum.flat_map(fn {point, _c} ->
      lookaround(point, pcb)
      |> Enum.filter(fn {_, c} -> c == "." end)
    end)
    |> Enum.into(MapSet.new())
    |> Enum.into([])
  end

  def lookaround({y, x} = _point, pcb) do
    # left, up, right, down
    [{0, -1}, {-1, 0}, {0, 1}, {1, 0}]
    |> Enum.map(fn {dy, dx} ->
      neighbour = {y + dy, x + dx}

      {neighbour, Map.get(pcb, neighbour, "#")}
    end)
  end
end
