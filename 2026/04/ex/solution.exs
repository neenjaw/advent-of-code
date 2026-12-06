defmodule Solution do
  @moduledoc """
  Puzzle logic for this day. Functions receive the raw input text.

  Each line of text in the list represents a single barcode. Barcodes consist of an ordered list of any of six colors: red (r), orange (o), yellow (y), green (g), blue (b), and violet (v).
  """

  @unknown ??

  def shortest_instruction(""), do: 0

  def shortest_instruction(string) when is_binary(string) do
    string_size = String.length(string)

    Enum.find(1..string_size, fn instruction_length ->
      valid_instruction?(string, string_size, instruction_length)
    end)
  end

  defp valid_instruction?(string, string_size, instruction_length) do
    result =
      Enum.reduce_while(0..(string_size - 1), %{}, fn index, committed_chars ->
        char = :binary.at(string, index)
        residue = rem(index, instruction_length)

        if char == @unknown do
          {:cont, committed_chars}
        else
          case Map.fetch(committed_chars, residue) do
            :error -> {:cont, Map.put(committed_chars, residue, char)}
            {:ok, ^char} -> {:cont, committed_chars}
            {:ok, _other} -> {:halt, :conflict}
          end
        end
      end)

    result != :conflict
  end

  def part1(input) do
    input
    |> lines()
    |> Enum.map(&shortest_instruction/1)
    |> Enum.sum()
  end

  def part2(input) do
    input
    |> lines()
    |> Enum.join()
    |> shortest_instruction()
  end

  defp lines(input), do: String.split(input, "\n", trim: true)
end
