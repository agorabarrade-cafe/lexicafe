defmodule LexicafeWeb.GameLiveFeedbackTest do
  use ExUnit.Case, async: false

  alias Ecto.Adapters.SQL.Sandbox
  alias Lexicafe.Repo
  alias Lexicafe.Game.{Engine, Match, Server}
  alias LexicafeWeb.GameLive
  alias Phoenix.LiveView.Socket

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
    assert_feedback(owner, @cross, false)
    assert_feedback(rival, @cross, false)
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
    assert {:ok, socket} = GameLive.mount(%{"code" => code}, %{"player_token" => token}, socket)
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
    html =
      socket.assigns
      |> GameLive.render()
      |> Phoenix.HTML.Safe.to_iodata()
      |> IO.iodata_to_binary()
      |> Floki.parse_fragment!()

    ids =
      html
      |> Floki.find("#game-board .board-cell:has(.letter-tile.highlighted)")
      |> Floki.attribute("id")

    assert ids == Enum.map(positions, &"cell-#{&1}")
    assert Floki.find(html, "#turn-notice .turn-notice") != [] == notice?
  end
end
