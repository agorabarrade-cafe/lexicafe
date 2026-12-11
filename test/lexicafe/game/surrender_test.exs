defmodule Lexicafe.Game.SurrenderTest do
  use ExUnit.Case, async: false

  alias Ecto.Adapters.SQL.Sandbox
  alias Lexicafe.{Games, Repo}
  alias Lexicafe.Game.{Engine, Match, Server}

  setup do
    :ok = Sandbox.checkout(Repo)
    Sandbox.mode(Repo, {:shared, self()})
    :ok
  end

  test "una incorporación y un cierre con la versión anterior son mutuamente excluyentes" do
    code = room("duo")

    race(code, fn -> Games.join(code, "guest") end, 0)
  end

  test "una jugada y una rendición con la versión anterior son mutuamente excluyentes" do
    code = room("duo")
    assert {:ok, %{version: 1}} = Games.join(code, "guest")

    placements =
      for {pos, index} <- Enum.with_index(58..61), do: %{"pos" => pos, "rack_index" => index}

    race(code, fn -> Games.place(code, "owner", placements) end, 1, "guest")
  end

  test "solo se persiste y difunde una confirmación, y se recupera al reiniciar la sala" do
    code = room("duo")
    assert {:ok, %{version: 1}} = Games.join(code, "guest")
    Phoenix.PubSub.subscribe(Lexicafe.PubSub, Games.topic(code))

    duplicate = fn -> Games.surrender(code, "owner", 1) end
    [first, second] = [Task.async(duplicate), Task.async(duplicate)] |> Task.await_many()
    assert Enum.count([first, second], &match?({:ok, %{version: 2}}, &1)) == 1
    assert Enum.count([first, second], &match?({:error, _}, &1)) == 1
    assert_receive :game_updated
    refute_receive :game_updated
    assert Repo.get_by!(Match, code: code).state["version"] == 2

    stop_supervised!({Server, code})
    start_room(code)
    assert {:ok, %{status: "finished", version: 2, result: result}} = Games.join(code, "guest")
    assert result == %{"reason" => "surrender", "by_seat" => 0, "winner_seat" => 1}
  end

  defp room(mode) do
    code = "S#{System.unique_integer([:positive])}"
    bag = ~w(C A F E S O L C A S A M I N P A N)
    state = Engine.new(code, mode, "owner", bag: bag)
    Repo.insert!(%Match{code: code, mode: mode, state: state})
    start_room(code)
    code
  end

  defp start_room(code) do
    start_supervised!(Supervisor.child_spec({Server, code}, id: {Server, code}))
  end

  defp race(code, other_mutation, version) do
    race(code, other_mutation, version, "owner")
  end

  defp race(code, other_mutation, version, player) do
    [a, b] =
      [
        Task.async(other_mutation),
        Task.async(fn -> Games.surrender(code, player, version) end)
      ]
      |> Task.await_many()

    assert Enum.count([a, b], &match?({:ok, _}, &1)) == 1
    assert Enum.count([a, b], &match?({:error, _}, &1)) == 1
    assert Repo.get_by!(Match, code: code).state["version"] == version + 1
  end
end
