defmodule Lexicafe.Game.TileBag do
  @moduledoc "Fichas y puntos de un juego original de palabras españolas."
  @quantities %{
    "A" => 9,
    "E" => 9,
    "O" => 7,
    "I" => 4,
    "U" => 4,
    "N" => 4,
    "R" => 4,
    "S" => 4,
    "L" => 3,
    "T" => 3,
    "D" => 3,
    "C" => 3,
    "M" => 2,
    "P" => 2,
    "B" => 1,
    "G" => 1,
    "V" => 1,
    "H" => 1,
    "F" => 1,
    "J" => 1,
    "Ñ" => 1,
    "Q" => 1,
    "X" => 1,
    "Z" => 1,
    "Y" => 1
  }
  @points %{
    "A" => 1,
    "E" => 1,
    "I" => 1,
    "O" => 1,
    "U" => 1,
    "N" => 1,
    "R" => 1,
    "S" => 1,
    "L" => 1,
    "T" => 1,
    "D" => 2,
    "G" => 2,
    "C" => 3,
    "M" => 3,
    "P" => 3,
    "B" => 3,
    "V" => 4,
    "H" => 4,
    "F" => 4,
    "Y" => 4,
    "Q" => 5,
    "J" => 8,
    "Ñ" => 8,
    "X" => 8,
    "Z" => 10
  }

  def new do
    @quantities
    |> Enum.flat_map(fn {letter, amount} -> List.duplicate(letter, amount) end)
    |> Enum.shuffle()
  end

  def points(letter), do: Map.fetch!(@points, letter)
  def draw(bag, amount) when amount >= 0, do: Enum.split(bag, amount)
end
