defmodule Solution.Pcb.FullReifier do
  @moduledoc """
  Solves the full-board constraint problem.

  It builds candidate shapes for each playable cell, propagates local
  connection constraints, then uses depth-first search for any remaining
  choices. Forced connections are tracked as components so premature loops
  can be rejected as soon as they form.
  """

  alias Solution.Pcb.FullReifier.ForcedComponents
  alias Solution.Pcb.Rules

  @pipe_specs Rules.pipe_specs()
  @pipe_shapes Rules.pipe_shapes()
  @directions Rules.directions()
  @offsets Rules.offsets()
  @opposite Rules.opposite()

  @doc "Returns a fully reified PCB, or raises if no single-loop solution exists."
  def solve(pcb) do
    domains = build_domains(pcb)

    with {:ok, domains, _changed} <-
           propagate_domains_from(domains, all_arcs(domains), MapSet.new()),
         {:ok, components} <- build_components(domains),
         {:ok, solution} <- dfs(domains, components) do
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
    case propagate_domains_from(domains, all_arcs(domains), MapSet.new()) do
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

  defp dfs(domains, components) do
    case choose_branch(domains, components) do
      nil ->
        if ForcedComponents.single_loop?(components), do: {:ok, domains}, else: :no_solution

      {point, candidates} ->
        Enum.reduce_while(candidates, :no_solution, fn character, _result ->
          case try_candidate(point, character, domains, components) do
            {:ok, solution} -> {:halt, {:ok, solution}}
            :no_solution -> {:cont, :no_solution}
          end
        end)
    end
  end

  defp choose_branch(domains, components) do
    endpoints =
      components
      |> ForcedComponents.endpoints()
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

  defp try_candidate(point, character, domains, components) do
    domains = Map.put(domains, point, [character])
    arcs = incoming_arcs(point, domains)

    case propagate_domains_from(domains, arcs, MapSet.new([point])) do
      {:error, _contradiction} ->
        :no_solution

      {:ok, domains, changed} ->
        case add_forced_edges(domains, changed, components) do
          {:ok, components} -> dfs(domains, components)
          {:error, _contradiction} -> :no_solution
        end
    end
  end

  defp build_components(domains) do
    points = Map.keys(domains)
    components = ForcedComponents.new(points)
    add_forced_edges(domains, points, components)
  end

  defp add_forced_edges(domains, changed, components) do
    Enum.reduce_while(changed, {:ok, components}, fn point, result ->
      Enum.reduce_while(@directions, result, fn direction, {:ok, components} ->
        adjacent = neighbour(point, direction)

        if Map.has_key?(domains, adjacent) and forced_edge?(domains, point, direction) do
          case ForcedComponents.add_edge(components, point, adjacent) do
            {:ok, components} -> {:cont, {:ok, components}}
            {:error, reason} -> {:halt, {:error, reason}}
          end
        else
          {:cont, {:ok, components}}
        end
      end)
      |> case do
        {:ok, components} -> {:cont, {:ok, components}}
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

defmodule Solution.Pcb.FullReifier.ForcedComponents do
  @moduledoc """
  Incremental union-find state for forced pipe connections.

  It tracks component membership, degrees, and open endpoints; closing a
  component before it covers every playable cell is rejected as a sub-loop.
  """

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

  def add_edge(components, point, adjacent) do
    edge = if point < adjacent, do: {point, adjacent}, else: {adjacent, point}

    if MapSet.member?(components.forced_edges, edge) do
      {:ok, components}
    else
      point_degree = Map.fetch!(components.degrees, point) + 1
      adjacent_degree = Map.fetch!(components.degrees, adjacent) + 1

      if point_degree > 2 or adjacent_degree > 2 do
        {:error, :degree_overflow}
      else
        endpoints =
          components.endpoints
          |> update_endpoint(point, point_degree)
          |> update_endpoint(adjacent, adjacent_degree)

        components = %{
          components
          | forced_edges: MapSet.put(components.forced_edges, edge),
            endpoints: endpoints,
            degrees:
              components.degrees
              |> Map.put(point, point_degree)
              |> Map.put(adjacent, adjacent_degree)
        }

        point_root = root(components, point)
        adjacent_root = root(components, adjacent)

        cond do
          point_root != adjacent_root ->
            {:ok, merge(components, point_root, adjacent_root)}

          Map.fetch!(components.component_sizes, point_root) == components.total_cells ->
            {:ok, components}

          true ->
            {:error, :premature_loop}
        end
      end
    end
  end

  def endpoints(%__MODULE__{} = components), do: components.endpoints

  def single_loop?(components) do
    case Map.keys(components.parents) do
      [] ->
        false

      [point | _] ->
        root = root(components, point)

        Map.fetch!(components.component_sizes, root) == components.total_cells and
          Enum.all?(components.degrees, fn {_point, degree} -> degree == 2 end)
    end
  end

  defp merge(components, left_root, right_root) do
    left_size = Map.fetch!(components.component_sizes, left_root)
    right_size = Map.fetch!(components.component_sizes, right_root)

    if left_size >= right_size do
      %{
        components
        | parents: Map.put(components.parents, right_root, left_root),
          component_sizes: Map.put(components.component_sizes, left_root, left_size + right_size)
      }
    else
      %{
        components
        | parents: Map.put(components.parents, left_root, right_root),
          component_sizes: Map.put(components.component_sizes, right_root, left_size + right_size)
      }
    end
  end

  defp root(components, point) do
    parent = Map.fetch!(components.parents, point)
    if parent == point, do: point, else: root(components, parent)
  end

  defp update_endpoint(endpoints, point, 1), do: MapSet.put(endpoints, point)
  defp update_endpoint(endpoints, point, 2), do: MapSet.delete(endpoints, point)
  defp update_endpoint(endpoints, _point, _degree), do: endpoints
end
