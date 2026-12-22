defmodule LexicafeWeb.GameLiveFeedbackTest do
  use ExUnit.Case, async: false

  alias Ecto.Adapters.SQL.Sandbox
  alias Lexicafe.Repo
  alias Lexicafe.Game.{Engine, Match, Rules, Server, TileBag}
  alias LexicafeWeb.GameLive
  alias Phoenix.LiveView.{Socket, Utils}

  @cross [49, 59, 60, 61, 71]

  setup do
    :ok = Sandbox.checkout(Repo)
    Sandbox.mode(Repo, {:shared, self()})
    :ok
  end

  test "la confirmación resalta el cruce en ambas sesiones y el aviso caduca con el realce" do
    code = room("duo", ~w(A R))
    owner = join(code, "owner")
    rival = join(code, "rival")

    owner = event(owner, "commit", %{})
    assert owner.assigns.game.version == 1
    assert_feedback(owner, [], false)

    owner = play_center(owner)
    assert_receive :game_updated
    rival = updated(rival)

    assert owner.assigns.game.last["words"] == ["PAN", "PAN"]
    assert owner.assigns.game.last == rival.assigns.game.last
    assert_feedback(owner, @cross, false)
    assert_feedback(rival, @cross, true)

    timer = rival.assigns.move_feedback_timer
    assert Process.read_timer(timer) in 1..4_000
    assert updated(rival).assigns.move_feedback_timer == timer
    assert_feedback(join(code, "rival"), [], false)

    rival = expire(rival, timer)
    assert_feedback(rival, [], false)
    assert_feedback(updated(rival), [], false)
    assert_feedback(expire(owner, owner.assigns.move_feedback_timer), [], false)
  end

  test "un pase reemplaza el realce y un vencimiento anterior no borra el aviso nuevo" do
    code = room("duo", ~w(A R))
    owner = join(code, "owner")
    rival = join(code, "rival")

    owner = play_center(owner)
    assert_receive :game_updated
    rival = updated(rival)
    old_timer = owner.assigns.move_feedback_timer

    rival = event(rival, "pass", %{})
    assert_receive :game_updated
    owner = updated(owner)

    assert is_nil(owner.assigns.game.last["positions"])
    assert_feedback(rival, [], false)
    assert_feedback(owner, [], true)
    assert Process.read_timer(old_timer) == false
    assert_feedback(expire(owner, old_timer), [], true)
    assert_feedback(expire(owner, owner.assigns.move_feedback_timer), [], false)
  end

  test "la práctica resalta sin aviso y los registros antiguos se pueden reabrir" do
    legacy = %{"by" => "owner", "words" => ["PAN"], "points" => 5}
    solo = room("solo", ~w(A R), legacy)
    owner = join(solo, "owner")

    assert owner.assigns.game.last == legacy
    assert_feedback(owner, [], false)
    assert_feedback(updated(owner), [], false)
    owner = play_center(owner)
    assert_feedback(owner, @cross, false)
  end

  test "la jugada que agota el atril se resalta en ambos tableros sin aviso de turno" do
    code = room("duo", ["A"])
    owner = join(code, "owner")
    rival = join(code, "rival")

    owner = play_center(owner)
    assert_receive :game_updated
    rival = updated(rival)

    assert owner.assigns.game.status == "finished"
    assert rival.assigns.game.status == "finished"
    assert %{kind: :word, label: "PAN", points: points} = owner.assigns.game.highlight
    assert points * 2 == owner.assigns.game.last["points"]
    assert rival.assigns.game.highlight == owner.assigns.game.highlight
    assert_feedback(owner, @cross, false)
    assert_feedback(rival, @cross, false)
  end

  test "reabrir una partida guardada conserva su inventario anterior de 97 fichas" do
    old_extras = ~w(A A A E E E O O I I U N R S S L T D C M P B G V H)
    code = "T#{System.unique_integer([:positive])}"
    state = Engine.new(code, "solo", "owner", bag: TileBag.new() ++ old_extras)
    Repo.insert!(%Match{code: code, mode: "solo", state: state})
    start_supervised!({Server, code})

    owner = join(code, "owner")
    assert owner.assigns.game.bag_count == 90
    assert owner.assigns.game.rack == hd(state["players"])["rack"]
    assert Repo.get_by!(Match, code: code).state == state
  end

  test "el duelo denso termina por cuatro pases y sincroniza el resultado" do
    code = "T#{System.unique_integer([:positive])}"
    state = Engine.new(code, "duo", "owner", bag: ~w(A Q))
    {:ok, state, true} = Engine.join(state, "rival")

    # Compact synthetic board with a legal PAN crossing left at the center.
    board =
      Enum.map(0..120, fn
        pos when (pos in 0..43 and pos != 38) or pos in 101..116 -> %{"letter" => "Z"}
        pos when pos in [49, 59] -> %{"letter" => "P"}
        pos when pos in [61, 71] -> %{"letter" => "N"}
        _ -> nil
      end)

    [owner, rival] = state["players"]

    state = %{
      state
      | "board" => board,
        "bag" => ["Z"],
        "passes" => 2,
        "players" => [owner, %{rival | "rack" => ["X"]}]
    }

    Repo.insert!(%Match{code: code, mode: "duo", state: state})
    start_supervised!({Server, code})
    owner = join(code, "owner")
    rival = join(code, "rival")

    selected = event(owner, "select", %{"index" => "0"})
    assert Floki.find(rendered(selected), "button.exchange-action:not([disabled])") != []

    selected = event(selected, "select", %{"index" => "1"})
    assert Floki.find(rendered(selected), "button.exchange-action[disabled]") != []

    owner = play_center(owner)
    assert_receive :game_updated
    rival = updated(rival)
    assert owner.assigns.game.bag_count == 0

    played = Repo.get_by!(Match, code: code).state
    assert played["passes"] == 0
    assert Enum.count(played["board"], &is_nil/1) == 57
    assert_no_legal_placement(played["board"], ["X"])
    assert_no_legal_placement(played["board"], ~w(Q Z))

    {rival, owner} = pass_and_sync(rival, owner)
    {owner, rival} = pass_and_sync(owner, rival)
    {rival, owner} = pass_and_sync(rival, owner)
    assert owner.assigns.game.status == "playing"
    {owner, rival} = pass_and_sync(owner, rival)

    assert owner.assigns.game.status == "finished"
    assert rival.assigns.game.status == "finished"
    assert owner.assigns.game.version == rival.assigns.game.version

    result = fn socket -> Floki.find(rendered(socket), "#game-result") end
    assert Floki.text(result.(owner)) =~ "GANA JUGADOR 1"
    assert result.(owner) == result.(rival)
  end

  test "suelta y recoloca una ficha repetida por índice, manteniendo la selección para intercambio" do
    code = room("solo", ~w(A A R E E S T O))
    owner = join(code, "owner")
    owner = event(owner, "select", %{"index" => "0"})
    owner = event(owner, "select", %{"index" => "1"})

    owner = drop(owner, "rack", 0, 58)
    html = rendered(owner)
    assert Floki.find(html, "#cell-58.provisional[data-rack-index='0']") != []
    assert Floki.find(html, "#rack-0[disabled]") != []
    assert Floki.find(html, "#rack-1.selected:not([disabled])") != []
    assert Floki.find(html, "#move-preview.invalid") != []

    owner = drop(owner, "board", 0, 60, %{"origin" => "58"})
    html = rendered(owner)
    assert Floki.find(html, "#cell-58[data-drop-cell='58']:not(.provisional)") != []
    assert Floki.find(html, "#cell-60.provisional[data-rack-index='0']") != []
    assert Floki.find(html, "#move-preview.valid .preview-points") |> Floki.text() =~ "+"

    owner = event(owner, "cell", %{"pos" => "60"})
    html = rendered(owner)
    assert Floki.find(html, "#rack-0:not([disabled])") != []
    assert Floki.find(html, "button.exchange-action:not([disabled])") != []
    assert Floki.find(html, "#rack-1.selected") != []

    clicked = event(owner, "cell", %{"pos" => "60"})
    assert Floki.find(rendered(clicked), "#cell-60.provisional[data-rack-index='1']") != []
    owner = drop(owner, "rack", 0, 58)
    owner = drop(owner, "board", 0, 60, %{"origin" => "58"})
    owner = event(owner, "commit", %{})
    assert Enum.sort(owner.assigns.game.last["positions"]) == @cross
    assert Floki.find(rendered(owner), "#cell-60.occupied:not(.provisional)") != []
    assert Floki.find(rendered(owner), "#cell-58:not(.occupied)") != []
  end

  test "rechaza destinos ocupados, orígenes inválidos y sueltas obsoletas" do
    code = room("duo", ~w(A A R))
    owner = join(code, "owner")
    rival = join(code, "rival")

    assert drop(rival, "rack", 0, 60) == rival
    assert drop(owner, "rack", 0, 60, %{"version" => "0"}) == owner
    assert drop(owner, "rack", -1, 60) == owner
    assert drop(owner, "rack", 3, 60) == owner
    assert drop(owner, "rack", 0, -1) == owner
    assert drop(owner, "rack", 0, 121) == owner
    assert drop(owner, "rack", 0, 59) == owner
    assert drop(owner, "board", 0, 60, %{"origin" => "59"}) == owner

    owner = drop(owner, "rack", 0, 60)
    assert drop(owner, "rack", 0, 58) == owner
    assert drop(owner, "rack", 1, 60) == owner
    assert drop(owner, "board", 1, 58, %{"origin" => "60"}) == owner
    assert drop(owner, "board", 0, 60, %{"origin" => "60"}) == owner
    assert drop(owner, "board", 0, 59, %{"origin" => "60"}) == owner

    committed = event(owner, "commit", %{})
    assert drop(owner, "board", 0, 58, %{"origin" => "60"}) == owner
    assert drop(committed, "rack", 0, 58) == committed
  end

  test "el borrador suena solo al cambiar mediante toque o arrastre" do
    owner = join(room("solo", ~w(A A R)), "owner") |> assert_sound([])
    owner = event(owner, "select", %{"index" => "0"}) |> assert_sound([])
    owner = event(owner, "cell", %{"pos" => "60"}) |> assert_sound([:tile])
    owner = drop(owner, "rack", 1, 60) |> assert_sound([])
    owner = drop(owner, "board", 0, 58, %{"origin" => "60"}) |> assert_sound([:tile])
    owner = event(owner, "cell", %{"pos" => "58"}) |> assert_sound([:remove])
    owner = event(owner, "clear", %{}) |> assert_sound([])
    owner = drop(owner, "rack", 1, 60) |> assert_sound([:tile])
    event(owner, "clear", %{}) |> assert_sound([:remove])
  end

  test "cada sesión emite un efecto por versión y reabrir es silencioso" do
    code = room("duo", ~w(A R))
    owner = join(code, "owner") |> assert_sound([])
    rival = join(code, "rival") |> assert_sound([])
    owner = event(owner, "commit", %{}) |> assert_sound([:error])
    owner = drop(owner, "rack", 0, 60) |> assert_sound([:tile])
    owner = event(owner, "commit", %{}) |> assert_sound([:word])
    assert_receive :game_updated
    owner = updated(owner) |> assert_sound([])
    rival = updated(rival) |> assert_sound([:turn])
    rival = updated(rival) |> assert_sound([])
    join(code, "rival") |> assert_sound([])

    rival = event(rival, "pass", %{}) |> assert_sound([:pass])
    assert_receive :game_updated
    updated(rival) |> assert_sound([])
    updated(owner) |> assert_sound([:turn])
  end

  test "el cambio de ficha y el pase tienen efectos distintos en práctica" do
    owner = join(room("solo", ~w(A A R E E S T O)), "owner")
    owner = event(owner, "select", %{"index" => "0"})
    owner = event(owner, "exchange", %{}) |> assert_sound([:exchange])
    owner = event(owner, "pass", %{}) |> assert_sound([:pass])
    assert owner.assigns.game.status == "finished"
    updated(owner) |> assert_sound([])
  end

  defp assert_sound(socket, effects) do
    assert Utils.get_push_events(socket) == Enum.map(effects, &["board-sound", %{effect: &1}])
    Utils.clear_temp(socket)
  end

  defp drop(socket, source, index, destination, extra \\ %{}) do
    params = %{
      "source" => source,
      "rack_index" => to_string(index),
      "destination" => to_string(destination),
      "version" => to_string(socket.assigns.game.version)
    }

    event(socket, "drop_tile", Map.merge(params, extra))
  end

  defp pass_and_sync(active, other) do
    active = event(active, "pass", %{})
    assert_receive :game_updated
    {active, updated(other)}
  end

  defp assert_no_legal_placement(board, rack) do
    free = for {nil, position} <- Enum.with_index(board), do: position
    singles = for letter <- rack, position <- free, do: [{position, %{"letter" => letter}}]

    pairs =
      for [first, second] <- [rack, Enum.reverse(rack)] |> Enum.uniq(),
          low <- free,
          high <- free,
          high > low,
          div(low, 11) == div(high, 11) or rem(low, 11) == rem(high, 11),
          do: [{low, %{"letter" => first}}, {high, %{"letter" => second}}]

    for placement <- singles ++ pairs do
      assert {:error, _} = Rules.evaluate(board, placement)
    end
  end

  defp room(mode, rack, last \\ nil) do
    code = "T#{System.unique_integer([:positive])}"
    state = Engine.new(code, mode, "owner", bag: rack)
    state = if mode == "duo", do: elem(Engine.join(state, "rival"), 1), else: state

    board =
      Enum.reduce([{49, "P"}, {59, "P"}, {61, "N"}, {71, "N"}], state["board"], fn
        {position, letter}, board -> List.replace_at(board, position, %{"letter" => letter})
      end)

    state = %{state | "board" => board, "last" => last}
    Repo.insert!(%Match{code: code, mode: mode, state: state})
    start_supervised!({Server, code})
    code
  end

  defp join(code, token) do
    socket = %Socket{transport_pid: self(), assigns: %{__changed__: %{}, flash: %{}}}

    assert {:ok, socket, layout: false} =
             GameLive.mount(%{"code" => code}, %{"player_token" => token}, socket)

    socket
  end

  defp play_center(socket) do
    socket
    |> event("select", %{"index" => "0"})
    |> event("cell", %{"pos" => "60"})
    |> event("commit", %{})
  end

  defp event(socket, name, params) do
    assert {:noreply, socket} = GameLive.handle_event(name, params, socket)
    socket
  end

  defp updated(socket) do
    assert {:noreply, socket} = GameLive.handle_info(:game_updated, socket)
    socket
  end

  defp expire(socket, timer) do
    assert {:noreply, socket} =
             GameLive.handle_info({:timeout, timer, :clear_move_feedback}, socket)

    socket
  end

  defp assert_feedback(socket, positions, notice?) do
    html = rendered(socket)

    ids =
      html
      |> Floki.find("#game-board .board-cell:has(.letter-tile.highlighted)")
      |> Floki.attribute("id")

    assert ids == Enum.map(positions, &"cell-#{&1}")
    assert Floki.find(html, "#turn-notice .turn-notice") != [] == notice?
  end

  defp rendered(socket) do
    socket.assigns
    |> GameLive.render()
    |> Phoenix.HTML.Safe.to_iodata()
    |> IO.iodata_to_binary()
    |> Floki.parse_fragment!()
  end
end
