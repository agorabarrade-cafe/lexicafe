defmodule LexicafeWeb.GameLiveSurrenderTest do
  use ExUnit.Case, async: false

  import Phoenix.ConnTest
  import Phoenix.LiveViewTest

  alias Ecto.Adapters.SQL.Sandbox
  alias Lexicafe.{Games, Repo}
  alias Lexicafe.Game.{Engine, Match, Server}

  @endpoint LexicafeWeb.Endpoint

  setup do
    :ok = Sandbox.checkout(Repo)
    Sandbox.mode(Repo, {:shared, self()})
    :ok
  end

  test "cancelar conserva el borrador y confirmar sin diálogo no cierra la práctica" do
    code = room("solo")
    owner = join(code, "owner")

    render_click(element(owner, "#rack-0"))
    render_click(element(owner, "#cell-60"))
    render_click(element(owner, "#rack-1"))
    render_click(owner, "confirm_surrender", %{"version" => "0"})
    refute has_element?(owner, "#game-result")

    open(owner)
    assert has_element?(owner, "#surrender-consequence", "conservarás los puntos")
    assert has_element?(owner, "#surrender-cancel[autofocus]")
    render_click(element(owner, "#surrender-cancel"))

    refute has_element?(owner, "#surrender-dialog")
    assert has_element?(owner, "#cell-60.provisional")
    assert has_element?(owner, "#rack-1.selected")
    assert {:ok, %{version: 0, status: "playing"}} = Games.snapshot(code, "owner")

    open(owner)
    confirm(owner)
    assert has_element?(owner, "#game-result", "Práctica terminada con 0 puntos.")
    refute has_element?(owner, "#cell-60.provisional")
    refute has_element?(owner, "#rack-1.selected")
    refute has_element?(owner, "#surrender-action")
  end

  test "la rendición se difunde al rival y conserva la última palabra confirmada" do
    code = room("duo")
    owner = join(code, "owner")
    rival = join(code, "guest")

    placements =
      for {pos, index} <- Enum.with_index(58..61), do: %{"pos" => pos, "rack_index" => index}

    assert {:ok, _} = Games.place(code, "owner", placements)
    assert {:ok, _} = Games.pass(code, "guest")
    assert {:ok, _} = Games.pass(code, "owner")

    assert has_element?(owner, "#surrender-action[phx-value-version='4']")
    open(owner)
    assert has_element?(owner, "#surrender-consequence", "ganará tu rival")
    confirm(owner)

    for view <- [owner, rival, join(code, "owner")] do
      assert has_element?(view, "#game-result", "Jugador 1 se rindió. Gana Jugador 2.")
      assert has_element?(view, "#game-result-seat-1[data-outcome='winner']", "Jugador 2")
      assert has_element?(view, "#game-result-seat-0[data-outcome='loser']", "Jugador 1")
      assert has_element?(view, "#game-result-highlight", "CAFE")
      assert has_element?(view, "#game-result-tiles", "4")
      assert has_element?(view, "#last-move", "CAFE")
      refute has_element?(view, "#turn-notice .turn-notice")
      refute has_element?(view, "#surrender-action")
      refute has_element?(view, "#surrender-dialog")
    end
  end

  test "una incorporación invalida la confirmación y exige volver a abrirla" do
    code = room("duo")
    owner = join(code, "owner")
    open(owner)
    assert has_element?(owner, "#surrender-consequence", "el enlace dejará de admitir jugadores")

    rival = join(code, "guest")
    assert has_element?(owner, "#surrender-action[phx-value-version='1']")
    refute has_element?(owner, "#surrender-dialog")

    open(owner)
    render_click(owner, "confirm_surrender", %{"version" => "0"})
    assert has_element?(owner, "#surrender-dialog")
    refute has_element?(rival, "#game-result")
    confirm(owner)
    assert has_element?(rival, "#game-result", "Gana Jugador 2.")
  end

  test "cerrar la espera muestra el cierre al anfitrión y bloquea el enlace" do
    code = room("duo")
    owner = join(code, "owner")
    open(owner)
    confirm(owner)

    assert has_element?(owner, "#game-result", "El anfitrión cerró la sala.")
    assert has_element?(join(code, "owner"), "#game-result", "El anfitrión cerró la sala.")
    assert has_element?(join(code, "guest"), ".not-found", "La partida ya terminó.")
  end

  test "cuatro pases muestran un empate y el resumen sin palabras" do
    code = room("duo")
    owner = join(code, "owner")
    rival = join(code, "guest")

    for _round <- 1..2 do
      render_click(element(owner, ".pass-action"))
      render_click(element(rival, ".pass-action"))
    end

    for view <- [owner, rival] do
      assert has_element?(view, "#game-result-dialog[aria-labelledby='game-result-title']")
      assert has_element?(view, "#game-result-seat-0[data-outcome='tie']")
      assert has_element?(view, "#game-result-seat-1[data-outcome='tie']")
      assert has_element?(view, "#game-result-highlight", "Sin palabras jugadas")
    end
  end

  defp room(mode) do
    code = "S#{System.unique_integer([:positive])}"
    bag = ~w(C A F E S O L C A S A M I N P A N)
    state = Engine.new(code, mode, "owner", bag: bag)
    Repo.insert!(%Match{code: code, mode: mode, state: state})
    start_supervised!({Server, code})
    code
  end

  defp join(code, token) do
    conn = Plug.Test.init_test_session(build_conn(), %{player_token: token})
    assert {:ok, view, _html} = live(conn, "/s/#{code}")
    view
  end

  defp open(view), do: render_click(element(view, "#surrender-action"))
  defp confirm(view), do: render_click(element(view, "#surrender-confirm"))
end
