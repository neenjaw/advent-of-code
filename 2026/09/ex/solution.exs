defmodule Solution do
  @moduledoc """
  Puzzle logic for this day. Functions receive the raw input text.
  """

  def part1(input) do
    input
    |> Solution.Pcb.from_board()
    |> Solution.Pcb.reify()
    |> Solution.Pcb.score()
  end
end

defmodule Solution.Pcb do
  @pipe_specs %{
    "|" => %{openings: [:up, :down], print_time: 2},
    "-" => %{openings: [:left, :right], print_time: 3},
    "F" => %{openings: [:right, :down], print_time: 5},
    "7" => %{openings: [:left, :down], print_time: 7},
    "L" => %{openings: [:up, :right], print_time: 11},
    "J" => %{openings: [:up, :left], print_time: 13}
  }

  @directions [:left, :up, :right, :down]
  @neighbour_opening %{left: :right, up: :down, right: :left, down: :up}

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
        case Map.get(@pipe_specs, c) do
          nil -> 0
          spec -> spec.print_time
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
    do_deduce(pcb, queue, MapSet.new(:queue.to_list(queue)))
  end

  defp do_deduce(pcb, queue, queued) do
    case :queue.out(queue) do
      {:empty, _queue} ->
        pcb

      {{:value, point}, queue} ->
        queued = MapSet.delete(queued, point)

        case Map.get(pcb, point) do
          "." ->
            case infer_connection(lookaround(point, pcb)) do
              "." ->
                do_deduce(pcb, queue, queued)

              connection ->
                pcb = Map.put(pcb, point, connection)

                {queue, queued} =
                  point
                  |> lookaround(pcb)
                  |> Enum.reduce({queue, queued}, fn {neighbour, _char}, {queue, queued} ->
                    if Map.get(pcb, neighbour) == "." and
                         not MapSet.member?(queued, neighbour) do
                      {:queue.in(neighbour, queue), MapSet.put(queued, neighbour)}
                    else
                      {queue, queued}
                    end
                  end)

                do_deduce(pcb, queue, queued)
            end

          _known_character ->
            do_deduce(pcb, queue, queued)
        end
    end
  end

  def infer_connection(neighbours) do
    statuses =
      Enum.zip(@directions, neighbours)
      |> Enum.map(fn {direction, {_coordinate, character}} ->
        status =
          cond do
            character == "." ->
              :unknown

            spec = Map.get(@pipe_specs, character) ->
              if @neighbour_opening[direction] in spec.openings, do: :open, else: :closed

            true ->
              :closed
          end

        {direction, status}
      end)

    matches =
      Enum.filter(@pipe_specs, fn {_character, %{openings: openings}} ->
        Enum.all?(statuses, fn {direction, status} ->
          case status do
            :unknown -> true
            :open -> direction in openings
            :closed -> direction not in openings
          end
        end)
      end)

    case matches do
      [{character, _spec}] -> character
      _ -> "."
    end
  end

  def get_pcb_queue(pcb) do
    pcb
    |> Enum.filter(fn {_point, character} -> Map.has_key?(@pipe_specs, character) end)
    |> Enum.flat_map(fn {point, _character} ->
      point
      |> lookaround(pcb)
      |> Enum.filter(fn {neighbour, _character} -> Map.get(pcb, neighbour) == "." end)
      |> Enum.map(fn {neighbour, _character} -> neighbour end)
    end)
    |> Enum.uniq()
    |> :queue.from_list()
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
