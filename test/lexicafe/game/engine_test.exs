defmodule Lexicafe.Game.EngineTest do
  use ExUnit.Case, async: true
  alias Lexicafe.Game.{Engine, TileBag}

  @bag ["C", "A", "F", "E", "S", "O", "L", "C", "A", "S", "A", "M", "I", "N", "P", "A", "N"]

  defp first_move do
    [
      %{"pos" => 58, "rack_index" => 0},
      %{"pos" => 59, "rack_index" => 1},
      %{"pos" => 60, "rack_index" => 2},
      %{"pos" => 61, "rack_index" => 3}
    ]
  end

  test "la bolsa nueva conserva las cantidades por letra y reparte siete por atril" do
    expected =
      for {count, letters} <- [
            {9, ~w(A E)},
            {7, ~w(O)},
            {4, ~w(I U N R S)},
            {3, ~w(L T D C)},
            {2, ~w(M P)},
            {1, ~w(B G V H F J Ñ Q X Z Y)}
          ],
          letter <- letters,
          into: %{},
          do: {letter, count}

    assert Enum.frequencies(TileBag.new()) == expected

    for mode <- ["solo", "duo"] do
      state = Engine.new("NEW", mode, "owner")
      assert length(state["bag"]) == 65
      assert Enum.map(state["players"], &length(&1["rack"])) == [7]
      assert inventory(state) == expected
    end

    # Fix the shuffle order to make the opening word predictable.
    rest = Enum.reduce(~w(C A F E S O L), TileBag.new(), &List.delete(&2, &1))
    state = Engine.new("NEWDUO", "duo", "owner", bag: ~w(C A F E S O L) ++ rest)

    assert {:ok, joined, true} = Engine.join(state, "guest")
    assert length(joined["bag"]) == 58
    assert Enum.map(joined["players"], &length(&1["rack"])) == [7, 7]
    assert inventory(joined) == expected

    assert {:ok, played} = Engine.place(joined, "owner", first_move())
    assert length(played["bag"]) == 54
    assert inventory(played) == expected

    assert {:ok, exchanged} = Engine.exchange(played, "guest", [0, 1])
    assert length(exchanged["bag"]) == 54
    assert inventory(exchanged) == expected
  end

  test "repone las últimas fichas, y termina cuando se agotan la bolsa y el atril" do
    state = Engine.new("END", "solo", "owner", bag: ~w(C A F E T E R A))
    assert {:ok, played} = Engine.place(state, "owner", first_move())
    assert played["bag"] == []
    assert hd(played["players"])["rack"] == ~w(T E R A)
    assert played["status"] == "playing"

    placements =
      for {position, index} <- Enum.with_index(62..65),
          do: %{"pos" => position, "rack_index" => index}

    assert {:ok, finished} = Engine.place(played, "owner", placements)
    assert finished["last"]["words"] == ["CAFETERA"]
    assert finished["status"] == "finished"
    assert Engine.public_view(finished, "owner").result == nil
    assert hd(finished["players"])["rack"] == []
    assert inventory(finished) == inventory(state)
  end

  test "rendirse fuera de turno da la victoria al rival y conserva la partida" do
    state = Engine.new("DUEL", "duo", "owner", bag: @bag)
    assert {:ok, joined, true} = Engine.join(state, "guest")
    assert {:ok, played} = Engine.place(joined, "owner", first_move())
    assert played["turn"] == 1
    [leader, rival] = played["players"]
    assert leader["score"] > rival["score"]

    assert {:error, _} = Engine.surrender(played, "visitor", played["version"])
    assert {:error, _} = Engine.surrender(played, "owner", joined["version"])
    assert {:ok, finished} = Engine.surrender(played, "owner", played["version"])

    result = %{"reason" => "surrender", "by_seat" => 0, "winner_seat" => 1}
    assert finished["result"] == result
    assert finished["status"] == "finished"
    assert finished["version"] == played["version"] + 1

    assert Map.drop(finished, ["result", "status", "version"]) ==
             Map.drop(played, ["status", "version"])

    assert Engine.public_view(finished, "guest").result == result
    assert {:error, _} = Engine.surrender(finished, "owner", played["version"])
    assert {:error, _} = Engine.surrender(finished, "guest", finished["version"])
  end

  test "la práctica y una sala en espera se cierran sin ganador" do
    solo = Engine.new("SOLO", "solo", "owner", bag: @bag)
    assert {:ok, played} = Engine.place(solo, "owner", first_move())
    assert {:ok, closed} = Engine.surrender(played, "owner", played["version"])

    assert Engine.public_view(closed, "owner").players ==
             Engine.public_view(played, "owner").players

    assert closed["result"]["winner_seat"] == nil

    waiting = Engine.new("WAIT", "duo", "owner", bag: @bag)
    assert {:error, _} = Engine.surrender(waiting, "guest", 0)
    assert {:ok, closed} = Engine.surrender(waiting, "owner", 0)
    assert closed["result"]["winner_seat"] == nil
    assert {:error, _} = Engine.join(closed, "guest")
    assert {:ok, ^closed, false} = Engine.join(closed, "owner")
  end

  defp inventory(state) do
    rack_tiles = Enum.flat_map(state["players"], & &1["rack"])
    board_tiles = for %{"letter" => letter} <- state["board"], do: letter
    Enum.frequencies(state["bag"] ++ rack_tiles ++ board_tiles)
  end

  test "solo: suma puntos, repone fichas y termina después de pases" do
    state = Engine.new("TEST01", "solo", "owner", bag: @bag)
    assert {:ok, played} = Engine.place(state, "owner", first_move())
    assert played["players"] |> hd() |> Map.fetch!("score") == 24
    assert length(hd(played["players"])["rack"]) == 7
    assert Enum.at(played["board"], 60)["letter"] == "F"
    assert {:ok, once} = Engine.pass(played, "owner")
    assert {:ok, twice} = Engine.pass(once, "owner")
    assert twice["status"] == "finished"
    assert Engine.public_view(twice, "owner").result == nil
  end

  test "duelo: asigna letras distintas, turnos y nunca filtra atril contrario" do
    state = Engine.new("TEST02", "duo", "owner", bag: @bag)
    assert {:ok, joined, true} = Engine.join(state, "guest")
    assert joined["status"] == "playing"
    assert {:error, _} = Engine.place(joined, "guest", first_move())
    assert {:ok, played} = Engine.place(joined, "owner", first_move())
    assert played["turn"] == 1
    view = Engine.public_view(played, "owner")
    assert view.my_turn == false
    refute Map.has_key?(hd(view.players), "rack")
    assert length(view.rack) == 6
    assert view.bag_count == 0

    assert {:ok, crossed} =
             Engine.place(played, "guest", [
               %{"pos" => 48, "rack_index" => 0},
               %{"pos" => 70, "rack_index" => 2},
               %{"pos" => 81, "rack_index" => 3}
             ])

    assert crossed["turn"] == 0
    assert crossed["last"]["words"] == ["CASA"]
  end

  test "rechaza usar una ficha dos veces o falsificar un índice" do
    state = Engine.new("TEST03", "solo", "owner", bag: @bag)
    cheat = [%{"pos" => 59, "rack_index" => 0}, %{"pos" => 60, "rack_index" => 0}]
    assert {:error, _} = Engine.place(state, "owner", cheat)
    assert {:error, _} = Engine.place(state, "owner", [%{"pos" => 500, "rack_index" => 0}])
  end

  test "una sala es idempotente para el mismo invitado y limitada a dos" do
    state = Engine.new("TEST04", "duo", "owner", bag: @bag)
    assert {:ok, joined, true} = Engine.join(state, "guest")
    assert {:ok, ^joined, false} = Engine.join(joined, "guest")
    assert {:error, "La sala está completa."} = Engine.join(joined, "intruder")
  end

  test "permite cambiar una ficha con bolsa disponible" do
    state = Engine.new("TEST05", "solo", "owner", bag: @bag)
    assert {:ok, next} = Engine.exchange(state, "owner", 1)
    assert length(hd(next["players"])["rack"]) == 7
    assert next["passes"] == 1
  end

  test "cambia varias letras seleccionadas en una sola acción, conservando el tamaño de la bolsa" do
    state = Engine.new("TEST06", "solo", "owner", bag: @bag)
    assert {:ok, next} = Engine.exchange(state, "owner", [0, 2, 5])
    assert length(hd(next["players"])["rack"]) == 7
    assert length(next["bag"]) == length(state["bag"])
    assert next["last"]["words"] == ["CAMBIÓ 3 FICHAS"]
    assert next["passes"] == 1
  end

  test "el cambio múltiple rechaza índices duplicados, vacíos o más que la bolsa" do
    state = Engine.new("TEST07", "solo", "owner", bag: @bag)
    assert {:error, _} = Engine.exchange(state, "owner", [])
    assert {:error, _} = Engine.exchange(state, "owner", [1, 1])
    assert {:error, _} = Engine.exchange(state, "owner", [0, 99])
    assert {:error, _} = Engine.exchange(state, "owner", [0, "2"])

    few_tiles = put_in(state["bag"], ["X"])
    assert {:error, _} = Engine.exchange(few_tiles, "owner", [0, 1])
  end
end
