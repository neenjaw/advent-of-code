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
        reify_fully(pcb)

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

  def build_domains(pcb) do
    Enum.reduce(pcb, %{}, fn
      {_point, "#"}, domains ->
        domains

      {point, "."}, domains ->
        Map.put(domains, point, @pipe_shapes)

      {point, character}, domains ->
        if Map.has_key?(@pipe_specs, character) do
          Map.put(domains, point, [character])
        else
          raise ArgumentError, "unknown PCB character: #{inspect(character)}"
        end
    end)
  end

  def propagate_domains(domains) do
    arcs = all_arcs(domains)

    case propagate_domains_from(domains, arcs, MapSet.new()) do
      {:ok, domains, _changed} -> {:ok, domains}
      {:error, contradiction} -> {:error, contradiction}
    end
  end

  defp propagate_domains_from(domains, arcs, changed) do
    propagate_queue(domains, :queue.from_list(arcs), MapSet.new(arcs), changed)
  end

  defp propagate_queue(domains, queue, queued, changed) do
    case :queue.out(queue) do
      {:empty, _queue} ->
        {:ok, domains, changed}

      {{:value, {point, direction}}, queue} ->
        queued = MapSet.delete(queued, {point, direction})
        neighbour = neighbour(point, direction)
        neighbour_domain = Map.get(domains, neighbour)

        reduced_domain =
          domains
          |> Map.fetch!(point)
          |> Enum.filter(&has_support?(&1, direction, neighbour_domain))

        cond do
          reduced_domain == [] ->
            {:error, {:empty_domain, point}}

          reduced_domain == Map.fetch!(domains, point) ->
            propagate_queue(domains, queue, queued, changed)

          true ->
            domains = Map.put(domains, point, reduced_domain)
            changed = MapSet.put(changed, point)

            {queue, queued} =
              enqueue_arcs(incoming_arcs(point, domains), queue, queued)

            propagate_queue(domains, queue, queued, changed)
        end
    end
  end

  defp all_arcs(domains) do
    for point <- Map.keys(domains), direction <- @directions do
      {point, direction}
    end
  end

  defp incoming_arcs(point, domains) do
    Enum.flat_map(@directions, fn direction ->
      adjacent = neighbour(point, direction)

      if Map.has_key?(domains, adjacent) do
        [{adjacent, @opposite[direction]}]
      else
        []
      end
    end)
  end

  defp enqueue_arcs(arcs, queue, queued) do
    Enum.reduce(arcs, {queue, queued}, fn arc, {queue, queued} ->
      if MapSet.member?(queued, arc) do
        {queue, queued}
      else
        {:queue.in(arc, queue), MapSet.put(queued, arc)}
      end
    end)
  end

  defp has_support?(shape, direction, nil) do
    not connects?(shape, direction)
  end

  defp has_support?(shape, direction, neighbour_domain) do
    Enum.any?(neighbour_domain, fn neighbour_shape ->
      connects?(shape, direction) ==
        connects?(neighbour_shape, @opposite[direction])
    end)
  end

  defp connects?(shape, direction) do
    direction in Map.fetch!(@pipe_specs, shape).openings
  end

  defp neighbour({y, x}, direction) do
    {dy, dx} = @offsets[direction]
    {y + dy, x + dx}
  end

  defp neighbour_character(point, direction, pcb) do
    coordinate = neighbour(point, direction)
    Map.get(pcb, coordinate, "#")
  end

  defp reify_fully(pcb) do
    domains = build_domains(pcb)

    with {:ok, domains, _changed} <-
           propagate_domains_from(domains, all_arcs(domains), MapSet.new()),
         {:ok, segments} <- build_segments(domains),
         {:ok, solution} <- dfs(domains, segments) do
      Enum.reduce(solution, pcb, fn {point, [character]}, repaired_pcb ->
        Map.put(repaired_pcb, point, character)
      end)
    else
      :no_solution ->
        raise ArgumentError, "could not reify PCB as a single connected loop"

      {:error, reason} ->
        raise ArgumentError, "could not reify PCB: #{inspect(reason)}"
    end
  end

  defp dfs(domains, segments) do
    case choose_branch(domains, segments) do
      nil ->
        if Solution.Pcb.Segments.single_loop?(segments), do: {:ok, domains}, else: :no_solution

      {point, candidates} ->
        Enum.reduce_while(candidates, :no_solution, fn character, _result ->
          case try_candidate(point, character, domains, segments) do
            {:ok, solution} -> {:halt, {:ok, solution}}
            :no_solution -> {:cont, :no_solution}
          end
        end)
    end
  end

  defp choose_branch(domains, segments) do
    endpoints =
      segments
      |> Solution.Pcb.Segments.endpoints()
      |> Enum.sort()

    best_endpoint_branch(endpoints, domains) || first_unresolved_branch(domains)
  end

  defp best_endpoint_branch(endpoints, domains) do
    endpoints
    |> Enum.map(&{&1, Map.fetch!(domains, &1)})
    |> Enum.reject(fn {_point, candidates} -> length(candidates) == 1 end)
    |> Enum.min_by(fn {_point, candidates} -> length(candidates) end, fn -> nil end)
  end

  defp first_unresolved_branch(domains) do
    Enum.find(domains, fn {_point, candidates} -> length(candidates) > 1 end)
  end

  defp try_candidate(point, character, domains, segments) do
    domains = Map.put(domains, point, [character])
    arcs = incoming_arcs(point, domains)

    case propagate_domains_from(domains, arcs, MapSet.new([point])) do
      {:error, _contradiction} ->
        :no_solution

      {:ok, domains, changed} ->
        case add_forced_edges(domains, changed, segments) do
          {:ok, segments} -> dfs(domains, segments)
          {:error, _contradiction} -> :no_solution
        end
    end
  end

  defp build_segments(domains) do
    points = Map.keys(domains)
    segments = Solution.Pcb.Segments.new(points)
    add_forced_edges(domains, points, segments)
  end

  defp add_forced_edges(domains, changed, segments) do
    Enum.reduce_while(changed, {:ok, segments}, fn point, result ->
      Enum.reduce_while(@directions, result, fn direction, {:ok, segments} ->
        adjacent = neighbour(point, direction)

        if Map.has_key?(domains, adjacent) and forced_edge?(domains, point, direction) do
          case Solution.Pcb.Segments.add_edge(segments, point, adjacent) do
            {:ok, segments} -> {:cont, {:ok, segments}}
            {:error, reason} -> {:halt, {:error, reason}}
          end
        else
          {:cont, {:ok, segments}}
        end
      end)
      |> case do
        {:ok, segments} -> {:cont, {:ok, segments}}
        {:error, reason} -> {:halt, {:error, reason}}
      end
    end)
  end

  defp forced_edge?(domains, point, direction) do
    adjacent = neighbour(point, direction)
    adjacent_domain = Map.get(domains, adjacent)

    adjacent_domain != nil and
      Enum.all?(Map.fetch!(domains, point), &connects?(&1, direction)) and
      Enum.all?(adjacent_domain, &connects?(&1, @opposite[direction]))
  end
end

defmodule Solution.Pcb.Segments do
  defstruct parents: %{},
            component_sizes: %{},
            degrees: %{},
            forced_edges: MapSet.new(),
            endpoints: MapSet.new(),
            total_cells: 0

  def new(points) do
    %__MODULE__{
      parents: Map.new(points, &{&1, &1}),
      component_sizes: Map.new(points, &{&1, 1}),
      degrees: Map.new(points, &{&1, 0}),
      total_cells: length(points)
    }
  end

  def add_edge(segments, point, adjacent) do
    edge = if point < adjacent, do: {point, adjacent}, else: {adjacent, point}

    if MapSet.member?(segments.forced_edges, edge) do
      {:ok, segments}
    else
      point_degree = Map.fetch!(segments.degrees, point) + 1
      adjacent_degree = Map.fetch!(segments.degrees, adjacent) + 1

      if point_degree > 2 or adjacent_degree > 2 do
        {:error, :degree_overflow}
      else
        endpoints =
          segments.endpoints
          |> update_endpoint(point, point_degree)
          |> update_endpoint(adjacent, adjacent_degree)

        segments = %{
          segments
          | forced_edges: MapSet.put(segments.forced_edges, edge),
            endpoints: endpoints,
            degrees:
              segments.degrees
              |> Map.put(point, point_degree)
              |> Map.put(adjacent, adjacent_degree)
        }

        point_root = root(segments, point)
        adjacent_root = root(segments, adjacent)

        cond do
          point_root != adjacent_root ->
            {:ok, merge(segments, point_root, adjacent_root)}

          Map.fetch!(segments.component_sizes, point_root) == segments.total_cells ->
            {:ok, segments}

          true ->
            {:error, :premature_loop}
        end
      end
    end
  end

  def endpoints(%__MODULE__{} = segments), do: segments.endpoints

  def single_loop?(segments) do
    case Map.keys(segments.parents) do
      [] ->
        false

      [point | _] ->
        root = root(segments, point)

        Map.fetch!(segments.component_sizes, root) == segments.total_cells and
          Enum.all?(segments.degrees, fn {_point, degree} -> degree == 2 end)
    end
  end

  defp merge(segments, left_root, right_root) do
    left_size = Map.fetch!(segments.component_sizes, left_root)
    right_size = Map.fetch!(segments.component_sizes, right_root)

    if left_size >= right_size do
      %{
        segments
        | parents: Map.put(segments.parents, right_root, left_root),
          component_sizes: Map.put(segments.component_sizes, left_root, left_size + right_size)
      }
    else
      %{
        segments
        | parents: Map.put(segments.parents, left_root, right_root),
          component_sizes: Map.put(segments.component_sizes, right_root, left_size + right_size)
      }
    end
  end

  defp root(segments, point) do
    parent = Map.fetch!(segments.parents, point)
    if parent == point, do: point, else: root(segments, parent)
  end

  defp update_endpoint(endpoints, point, 1), do: MapSet.put(endpoints, point)
  defp update_endpoint(endpoints, point, 2), do: MapSet.delete(endpoints, point)
  defp update_endpoint(endpoints, _point, _degree), do: endpoints
end
