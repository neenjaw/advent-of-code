defmodule TimeValue do
  @moduledoc "Pure operations for transforming a time value."

  def apply_operation(:oct, value), do: value |> Integer.to_string(8) |> String.to_integer()
  def apply_operation(:bksp, value) when value >= 10, do: div(value, 10)
  def apply_operation(:bksp, _value), do: 0
  def apply_operation({:mul, m}, value), do: value * m
  def apply_operation({:div, d}, value), do: div(value, d)

  def apply_operation({:tr, a, b}, value),
    do: value |> Integer.to_string() |> String.replace(a, b) |> String.to_integer()

  def apply_operation({:val, a}, value), do: value * 10 + a

  def apply_operation(operation, value) do
    raise ArgumentError,
          "Could not apply #{inspect(operation)} to #{inspect(value)}"
  end

  @doc "Returns the values produced by applying each operation once."
  def successors(operations, value), do: Enum.map(operations, &apply_operation(&1, value))
end

defmodule Solution do
  @moduledoc """
  Puzzle logic for this day. Functions receive the raw input text.
  """

  defp parse_operation("oct"), do: :oct
  defp parse_operation("bksp"), do: :bksp
  defp parse_operation(<<"*", rest::binary-size(1)>>), do: {:mul, String.to_integer(rest)}
  defp parse_operation(<<"/", rest::binary-size(1)>>), do: {:div, String.to_integer(rest)}
  defp parse_operation(<<a::binary-size(1), "->", b::binary-size(1)>>), do: {:tr, a, b}
  defp parse_operation(<<a::binary-size(1)>>), do: {:val, String.to_integer(a)}
  defp parse_operation(token), do: raise(ArgumentError, "Unknown operation: #{inspect(token)}")

  defp parse_operations(string_operations) do
    string_operations
    |> Enum.map(&parse_operation/1)
  end

  @zero 0

  defp collect_time_values(operations, opts) do
    limits = %{
      max_steps: Keyword.get(opts, :max_steps),
      max_time_value: Keyword.get(opts, :max_time_value)
    }

    do_collect(
      operations,
      [{@zero, 0}],
      MapSet.new(),
      MapSet.new(),
      limits
    )
  end

  defp do_collect(_operations, [], _visited, time_values, _limits), do: time_values

  defp do_collect(
         operations,
         [{value, steps} = state | pending],
         visited,
         time_values,
         limits
       ) do
    key = memo_key(state, limits)

    if MapSet.member?(visited, key) do
      do_collect(operations, pending, visited, time_values, limits)
    else
      visited = MapSet.put(visited, key)
      next_values = next_values(operations, value, steps, limits)

      time_values = Enum.reduce(next_values, time_values, &MapSet.put(&2, &1))
      next_states = Enum.map(next_values, &{&1, steps + 1})

      do_collect(
        operations,
        next_states ++ pending,
        visited,
        time_values,
        limits
      )
    end
  end

  defp memo_key({value, steps}, %{max_steps: max_steps}) when is_integer(max_steps),
    do: {value, steps}

  defp memo_key({value, _steps}, _limits), do: value

  defp next_values(operations, value, steps, limits) do
    if reached_step_limit?(steps, limits) do
      []
    else
      operations
      |> TimeValue.successors(value)
      |> Enum.filter(&within_time_limit?(&1, limits.max_time_value))
    end
  end

  defp reached_step_limit?(_steps, %{max_steps: nil}), do: false
  defp reached_step_limit?(steps, %{max_steps: max_steps}), do: steps >= max_steps

  defp within_time_limit?(_value, nil), do: true
  defp within_time_limit?(value, max_time_value), do: value <= max_time_value

  def part1(input) do
    input
    |> parse()
    |> parse_operations()
    |> collect_time_values(max_steps: 3)
    |> Enum.sum()
  end

  def part2(input) do
    input
    |> parse()
    |> parse_operations()
    |> collect_time_values(max_time_value: 9999)
    |> Enum.sum()
  end

  defp parse(input), do: String.split(input, ~r/\s+|\[|\]/, trim: true)
end
