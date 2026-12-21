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

  def part2(input) do
    input
    |> Solution.Pcb.from_board()
    |> Solution.Pcb.reify(full: true)
    |> Solution.Pcb.score()
  end
end

defmodule Solution.Pcb.Rules do
  @pipe_specs %{
    "|" => %{openings: [:up, :down], print_time: 2},
    "-" => %{openings: [:left, :right], print_time: 3},
    "F" => %{openings: [:right, :down], print_time: 5},
    "7" => %{openings: [:left, :down], print_time: 7},
    "L" => %{openings: [:up, :right], print_time: 11},
    "J" => %{openings: [:up, :left], print_time: 13}
  }

  @pipe_shapes Enum.sort(Map.keys(@pipe_specs))
  @directions [:left, :up, :right, :down]
  @offsets %{left: {0, -1}, up: {-1, 0}, right: {0, 1}, down: {1, 0}}
  @opposite %{left: :right, up: :down, right: :left, down: :up}

  def pipe_specs, do: @pipe_specs
  def pipe_shapes, do: @pipe_shapes
  def directions, do: @directions
  def offsets, do: @offsets
  def opposite, do: @opposite
end

Code.require_file("full_reifier.exs", __DIR__)

defmodule Solution.Pcb.Neighbours do
  @enforce_keys [:left, :up, :right, :down]
  defstruct [:left, :up, :right, :down]

  @type t :: %__MODULE__{
          left: String.t(),
          up: String.t(),
          right: String.t(),
          down: String.t()
        }
end

defmodule Solution.Pcb do
  alias Solution.Pcb.Neighbours
  alias Solution.Pcb.Rules

  @pipe_specs Rules.pipe_specs()
  @directions Rules.directions()
  @offsets Rules.offsets()
  @opposite Rules.opposite()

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

  @doc """
  Reconstructs pipe shapes on the PCB.

  By default, only locally deducible shapes are filled. Pass `full: true` to
  find a complete assignment where every non-obstacle cell belongs to one loop.
  """
  @spec reify(map()) :: map()
  @spec reify(map(), keyword()) :: map()
  def reify(pcb, opts \\ [])

  def reify(pcb, opts) when is_list(opts) do
    pcb = add_corners(pcb)

    case Keyword.get(opts, :full, false) do
      true ->
        Solution.Pcb.FullReifier.solve(pcb)

      false ->
        deduce(pcb)

      value ->
        raise ArgumentError, "expected :full to be a boolean, got: #{inspect(value)}"
    end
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
          case lookaround(p, pcb) do
            %Neighbours{left: "#", up: "#"} ->
              {p, "F"}

            %Neighbours{up: "#", right: "#"} ->
              {p, "7"}

            %Neighbours{right: "#", down: "#"} ->
              {p, "J"}

            %Neighbours{left: "#", down: "#"} ->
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
            case deduce_shape(lookaround(point, pcb)) do
              "." ->
                do_deduce(pcb, queue, queued)

              connection ->
                pcb = Map.put(pcb, point, connection)

                {queue, queued} =
                  Enum.reduce(@directions, {queue, queued}, fn direction, {queue, queued} ->
                    neighbour = neighbour(point, direction)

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

  @doc """
  Deduces the pipe shape at a cell from its four neighbours.

  `neighbours` must be the `%Neighbours{}` returned by `lookaround/2`, with a
  character for each direction. Returns the unique compatible pipe glyph, or
  `"."` when the shape is still ambiguous or no shape fits.
  """
  def deduce_shape(%Neighbours{} = neighbours) do
    statuses =
      Enum.map(@directions, fn direction ->
        character = Map.fetch!(neighbours, direction)

        status =
          cond do
            character == "." ->
              :unknown

            spec = Map.get(@pipe_specs, character) ->
              if @opposite[direction] in spec.openings, do: :open, else: :closed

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
      Enum.flat_map(@directions, fn direction ->
        neighbour = neighbour(point, direction)
        if Map.get(pcb, neighbour) == ".", do: [neighbour], else: []
      end)
    end)
    |> Enum.uniq()
    |> :queue.from_list()
  end

  def lookaround({y, x} = _point, pcb) do
    point = {y, x}

    %Neighbours{
      left: neighbour_character(point, :left, pcb),
      up: neighbour_character(point, :up, pcb),
      right: neighbour_character(point, :right, pcb),
      down: neighbour_character(point, :down, pcb)
    }
  end

  defp neighbour({y, x}, direction) do
    {dy, dx} = @offsets[direction]
    {y + dy, x + dx}
  end

  defp neighbour_character(point, direction, pcb) do
    coordinate = neighbour(point, direction)
    Map.get(pcb, coordinate, "#")
  end
end
