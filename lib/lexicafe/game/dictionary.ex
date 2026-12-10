defmodule Lexicafe.Game.Dictionary do
  @moduledoc """
  Diccionario local del juego (palabras normalizadas a mayúsculas).

  El léxico ampliado usa formas del diccionario morfológico español de
  FreeLing y un vocabulario de café de especialidad. Si no se ha generado,
  el juego usa la lista demo junto con el vocabulario cafetero.

  Las vocales con tilde se igualan, pero N y Ñ son letras distintas.
  """

  @key {__MODULE__, :words}
  @extended "es_lexicafe_spanish.txt"

  def normalized(word) when is_binary(word) do
    word
    |> String.upcase()
    |> String.replace("Á", "A")
    |> String.replace("É", "E")
    |> String.replace("Í", "I")
    |> String.replace("Ó", "O")
    |> String.replace("Ú", "U")
    |> String.replace("Ü", "U")
  end

  def valid?(word) when is_binary(word), do: MapSet.member?(words(), normalized(word))
  def size, do: MapSet.size(words())

  def source do
    if File.exists?(path(@extended)), do: :extended, else: :demo
  end

  defp words do
    case :persistent_term.get(@key, nil) do
      nil ->
        set = load_words()
        :persistent_term.put(@key, set)
        set

      set ->
        set
    end
  end

  defp load_words do
    files =
      case source() do
        :extended -> [@extended]
        :demo -> ["es_mx_demo.txt", "es_cafe_especialidad.txt"]
      end

    files
    |> Stream.flat_map(fn file -> File.stream!(path(file), [], :line) end)
    |> Stream.map(&String.trim/1)
    |> Stream.reject(&String.starts_with?(&1, "#"))
    |> Stream.flat_map(&String.split/1)
    |> Stream.map(&normalized/1)
    |> MapSet.new()
  end

  defp path(file), do: Path.join([to_string(:code.priv_dir(:lexicafe)), "dictionary", file])
end
