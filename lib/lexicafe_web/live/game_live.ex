defmodule LexicafeWeb.GameLive do
  use Phoenix.LiveView
  alias Lexicafe.Games
  alias Lexicafe.Game.{Rules, TileBag}
  alias LexicafeWeb.{Layouts, Presence}

  @activity_timeout_ms 3_000
  @move_feedback_timeout_ms 4_000

  @impl true
  def mount(%{"code" => raw_code}, session, socket) do
    socket =
      assign(socket,
        code: String.upcase(raw_code),
        token: session["player_token"],
        game: nil,
        draft: %{},
        selected: [],
        surrender_version: nil,
        player_presence: [],
        activity: nil,
        activity_timer: nil,
        move_feedback_timer: nil,
        highlighted_positions: [],
        turn_notice?: false,
        error: nil
      )

    if connected?(socket), do: join_room(socket), else: {:ok, socket, layout: false}
  end

  defp join_room(socket) do
    %{code: code, token: token} = socket.assigns

    Phoenix.PubSub.subscribe(Lexicafe.PubSub, Games.topic(code))

    case Games.join(code, token) do
      {:ok, game} ->
        Phoenix.PubSub.subscribe(Lexicafe.PubSub, Games.presence_topic(code))

        Presence.track(self(), Games.presence_topic(code), token, %{
          connected_at: System.system_time(:second)
        })

        {:ok, assign(socket, game: game, player_presence: Games.player_presence(code)),
         layout: false}

      {:error, reason} ->
        Phoenix.PubSub.unsubscribe(Lexicafe.PubSub, Games.topic(code))
        {:ok, assign(socket, error: reason), layout: false}
    end
  end

  @impl true
  def render(assigns) do
    assigns = assign(assigns, :move_preview, preview_state(assigns.game, assigns.draft))

    ~H"""
    <Layouts.app flash={@flash}>
    <main
      id="game-page"
      class="game-page page"
      phx-hook="TileDrag"
      data-drag-version={if(@game && @game.my_turn, do: @game.version)}
    >
      <header class="game-topbar">
        <a href="/" class="back-link" aria-label="Ir al inicio">‹ SALIR</a>
        <div class="brand-small">LEXI<span>CAFÉ</span></div>
        <button :if={@game && @game.mode == "duo"} type="button" id="copy-invite" phx-hook="CopyInvite" class="room-chip room-share-button" aria-label={"Copiar enlace de sala #{@code}"} title="Copiar enlace de invitación">
          <span class="share-code">{@code}</span><span class="share-action"><span aria-hidden="true">⧉</span> COPIAR</span>
        </button>
        <span :if={is_nil(@game) or @game.mode == "solo"} class="room-chip">{@code}</span>
      </header>

      <div id="turn-notice" role="status" aria-atomic="true">
        <div :if={@turn_notice?} class="turn-notice">
          <span aria-hidden="true" class="turn-notice-icon">☕</span>
          <span>
            <strong>¡ES TU TURNO!</strong>
            <span class="turn-notice-detail">Sirve tu próxima palabra.</span>
          </span>
        </div>
      </div>

      <%= if @game do %>
        <section class="game-heading">
          <div class="game-kicker">PALABRAS · PIXELES · CAFÉ</div>
          <h1>{if @game.mode == "solo", do: "PRÁCTICA", else: "DUELO DE PALABRAS"}</h1>
        </section>

        <section class="scoreboard" aria-label="Puntuación">
          <%= for player <- @game.players do %>
            <% presence = Enum.at(@player_presence, player.seat, %{online?: false, activity: nil}) %>
            <div
              class={["player-card", if(@game.active_seat == player.seat and @game.status == "playing", do: "on-turn", else: "off-turn")]}
              id={"player-#{player.seat}"}
              aria-label={"#{player.name}: #{player.score} puntos"}
            >
              <div class="player-label">
                {player.name}
                <span :if={player.me}>(TÚ)</span>
                <small :if={@game.mode == "duo"} class={if(presence.online?, do: "online", else: "offline")}></small>
              </div>
              <div class="player-stat-row">
                <strong class="player-score">{player.score}</strong>
                <span class="score-caption">PUNTOS</span>
                <span :if={@game.active_seat == player.seat and @game.status == "playing"} class="turn-tag">TURNO</span>
              </div>
              <p
                :if={@game.mode == "duo" && !player.me}
                id={"player-activity-#{player.seat}"}
                class="player-activity"
                role="status"
              >
                {activity_message(presence.activity)}
              </p>
            </div>
          <% end %>
          <div :if={@game.mode == "solo"} class="solo-note">OBJETIVO: crea todas las palabras que puedas.</div>
        </section>

        <div :if={@game.status == "waiting"} class="banner waiting player-waiting" role="status">
          Esperando al segundo jugador. Comparte el código <strong>{@code}</strong>.
        </div>
        <section :if={@game.status == "finished"} class="game-finish-summary" aria-label="Resultado de la partida">
          <p id="game-result" class="banner finished" role="status">{result_label(@game)}</p>
          <button type="button" id="game-result-open" class="pixel-button secondary" aria-haspopup="dialog" aria-controls="game-result-dialog">
            Ver resultados
          </button>
          <.game_result_dialog game={@game} />
        </section>
        <div class="invite-row board-tools">
          <button type="button" id="board-sound" class="board-sound" phx-hook="BoardSound" phx-update="ignore" aria-label="Sonido del tablero" aria-pressed="false">
            <span class="board-sound-icon" aria-hidden="true"></span>
            <span class="board-sound-label">
              Sonido
              <span class="board-sound-state" aria-hidden="true">desactivado</span>
            </span>
          </button>
          <span>FICHAS EN LA BOLSA <strong>{@game.bag_count}</strong></span>
        </div>

        <section
          id="game-board"
          class="board-panel"
          data-preview={@move_preview.kind}
          aria-label="Tablero de 11 por 11"
        >
          <div class="board-grid">
            <%= for {_value, index} <- Enum.with_index(@game.board) do %>
              <% letter = tile_at(@game, @draft, index) %>
              <% provisional = Map.has_key?(@draft, index) %>
              <button
                type="button"
                id={"cell-#{index}"}
                phx-click="cell"
                phx-value-pos={index}
                data-drop-cell={if(@game.my_turn and is_nil(letter), do: index)}
                data-drag-source={if(@game.my_turn and provisional, do: "board")}
                data-rack-index={Map.get(@draft, index)}
                disabled={not @game.my_turn or (not provisional and is_nil(letter) and @selected == [])}
                class={["board-cell", bonus_class(index), if(letter, do: "occupied", else: ""), if(provisional, do: "provisional", else: "")]}
                aria-label={cell_label(letter, index, provisional)}
              >
                <%= if letter do %>
                  <span class={[
                    "letter-tile",
                    not provisional and index in @highlighted_positions && "highlighted"
                  ]}>
                    <b>{letter}</b><small>{TileBag.points(letter)}</small>
                  </span>
                <% else %>
                  <span class="bonus-label">{bonus_label(index)}</span>
                <% end %>
              </button>
            <% end %>
          </div>
          <div class="bonus-legend"><span>2L/3L = LETRA</span><span>2P/3P = PALABRA</span><span>★ = CENTRO</span></div>
        </section>

        <section class="rack-panel" aria-label="Tus fichas">
          <div class="rack-heading"><span>TUS LETRAS</span><span>{map_size(@draft)} colocadas · {length(@selected)} seleccionadas</span></div>
          <div class="tile-rack">
            <%= for {letter, index} <- Enum.with_index(@game.rack) do %>
              <button
                id={"rack-#{index}"}
                type="button"
                phx-click="select"
                phx-value-index={index}
                data-drag-source={if(@game.my_turn and not rack_used?(@draft, index), do: "rack")}
                data-rack-index={index}
                disabled={not @game.my_turn or rack_used?(@draft, index)}
                class={["rack-tile", if(index in @selected, do: "selected", else: ""), if(List.last(@selected) == index, do: "active-selection", else: ""), if(rack_used?(@draft, index), do: "used", else: "")]}
                aria-label={"Seleccionar #{letter}, #{TileBag.points(letter)} puntos"}
              >
                <span>{letter}</span><small>{TileBag.points(letter)}</small>
              </button>
            <% end %>
          </div>
          <div id="move-preview" class={["move-preview", Atom.to_string(@move_preview.kind)]} role="status" aria-live="polite" aria-atomic="true">
            <%= if @move_preview.kind == :valid do %>
              <span class="preview-symbol" aria-hidden="true">✓</span>
              <div class="preview-description">
                <span class="preview-eyebrow">PALABRA VÁLIDA</span>
                <strong class="preview-word">{Enum.join(@move_preview.words, " + ")}</strong>
                <span class="preview-detail">Puntuación estimada de la jugada</span>
              </div>
              <div class="preview-points"><strong>+{@move_preview.score}</strong><span>PUNTOS</span></div>
            <% else %>
              <span class="preview-symbol" aria-hidden="true">{if(@move_preview.kind == :invalid, do: "!", else: "?")}</span>
              <div class="preview-description">
                <span class="preview-eyebrow">{if(@move_preview.kind == :invalid, do: "JUGADA NO VÁLIDA", else: "VISTA PREVIA")}</span>
                <strong class="preview-word">{if(@move_preview.kind == :invalid, do: @move_preview.letters, else: "FORMA UNA PALABRA")}</strong>
                <span class="preview-detail">{if(@move_preview.kind == :invalid, do: @move_preview.reason, else: "Coloca letras en el tablero para calcular sus puntos.")}</span>
              </div>
              <div class="preview-points"><strong>—</strong><span>PUNTOS</span></div>
            <% end %>
          </div>
          <button type="button" class="pixel-button primary play-word-button" phx-click="commit" disabled={not @game.my_turn or @move_preview.kind != :valid}>
            <span class="action-sprite sprite-play" aria-hidden="true"></span>
            <span>JUGAR PALABRA</span>
          </button>
          <div class="secondary-actions" role="group" aria-label="Acciones secundarias">
            <button type="button" class="secondary-action pass-action" phx-click="pass" disabled={not @game.my_turn}>
              <span class="action-sprite sprite-pass" aria-hidden="true"></span><span>PASAR TURNO</span>
            </button>
            <button type="button" class="secondary-action exchange-action" phx-click="exchange" disabled={not @game.my_turn or @selected == [] or map_size(@draft) > 0 or @game.bag_count < length(@selected)} aria-label={"Cambiar #{length(@selected)} letras seleccionadas"}>
              <span class="action-sprite sprite-exchange" aria-hidden="true"></span>
              <span>CAMBIAR LETRAS <small :if={@selected != []}>{length(@selected)}</small></span>
            </button>
            <button type="button" class="secondary-action clear-action" phx-click="clear" disabled={not @game.my_turn or (map_size(@draft) == 0 and @selected == [])}>
              <span class="action-sprite sprite-clear" aria-hidden="true"></span><span>BORRAR SELECCIÓN</span>
            </button>
          </div>
          <button
            :if={@game.status in ["waiting", "playing"]}
            type="button"
            id="surrender-action"
            class="surrender-action"
            phx-click="open_surrender"
            phx-value-version={@game.version}
            aria-haspopup="dialog"
          >
            <span class="action-sprite sprite-surrender" aria-hidden="true"></span>
            <span>Rendirse</span>
          </button>
          <dialog
            :if={@surrender_version != nil}
            id="surrender-dialog"
            class="panel surrender-dialog"
            phx-hook="SurrenderDialog"
            phx-update="ignore"
            aria-labelledby="surrender-title"
            aria-describedby="surrender-consequence"
          >
            <h2 id="surrender-title">¿Rendirse?</h2>
            <p id="surrender-consequence">{surrender_consequence(@game)}</p>
            <div class="surrender-controls">
              <button type="button" id="surrender-cancel" class="secondary-action" phx-click="cancel_surrender" autofocus>
                Cancelar
              </button>
              <button
                type="button"
                id="surrender-confirm"
                class="secondary-action"
                phx-click="confirm_surrender"
                phx-value-version={@surrender_version}
              >
                Confirmar rendición
              </button>
            </div>
          </dialog>
          <details class="help-details">
            <summary>¿CÓMO JUGAR Y CUÁNDO TERMINA LA PARTIDA?</summary>
            <p>Selecciona una o varias letras en tu atril y luego toca una casilla libre del tablero. Se coloca la última letra seleccionada. Toca una casilla provisional para devolver esa letra al atril. Las letras ya confirmadas no se pueden retirar.</p>
            <p>Si no puedes formar una palabra válida, usa Pasar turno aunque queden casillas libres. La partida termina tras 2 turnos seguidos sin colocar fichas en modo solo o 4 en duelo. Cambiar letras también cuenta como un turno sin colocar. Una jugada válida reinicia el conteo. La partida también termina si se agotan la bolsa y un atril, o si alguien confirma que se rinde.</p>
          </details>
        </section>

        <div :if={@game.last} id="last-move" class="last-move" role="status">
          <span>ÚLTIMA JUGADA</span>
          <strong>{Enum.join(@game.last["words"], " · ")}</strong>
          <b>+{@game.last["points"]}</b>
        </div>
        <p :if={@flash["error"]} class="flash error" role="alert">{@flash["error"]}</p>
        <p :if={@flash["info"]} class="flash info" role="status">{@flash["info"]}</p>
      <% else %>
        <p :if={is_nil(@error)} id="room-connecting" class="banner waiting" role="status">
          Conectando a la sala…
        </p>
        <div :if={@error} class="panel not-found">
          <h1>NO SE PUDO ABRIR LA SALA</h1>
          <p>{@error}</p>
          <a href="/" class="pixel-button primary">VOLVER AL INICIO</a>
        </div>
      <% end %>
    </main>
    </Layouts.app>
    """
  end

  @impl true
  def handle_event("select", %{"index" => raw}, socket) do
    with {:ok, index} <- parse_int(raw),
         true <- socket.assigns.game.my_turn,
         true <- index >= 0 and index < length(socket.assigns.game.rack),
         false <- rack_used?(socket.assigns.draft, index) do
      next =
        if index in socket.assigns.selected do
          List.delete(socket.assigns.selected, index)
        else
          socket.assigns.selected ++ [index]
        end

      {:noreply,
       socket |> assign(selected: next) |> show_activity(:choosing) |> clear_flash(:error)}
    else
      _ -> {:noreply, socket}
    end
  end

  def handle_event("cell", %{"pos" => raw}, socket) do
    with {:ok, pos} <- parse_int(raw),
         true <- pos in 0..120,
         true <- socket.assigns.game.my_turn do
      draft = socket.assigns.draft

      cond do
        Map.has_key?(draft, pos) ->
          {:noreply, update_draft(socket, Map.delete(draft, pos), :remove)}

        Enum.at(socket.assigns.game.board, pos) != nil ->
          {:noreply, socket}

        socket.assigns.selected == [] ->
          # La última letra seleccionada se consume al colocarla. No lanzar un error
          # obsoleto al tocar otra casilla sin letras pendientes.
          {:noreply, socket}

        true ->
          index = List.last(socket.assigns.selected)

          {:noreply,
           socket
           |> place_from_rack(draft, pos, index)}
      end
    else
      _ -> {:noreply, socket}
    end
  end

  def handle_event("drop_tile", params, socket) when is_map(params) do
    %{game: game, draft: draft, code: code, token: token} = socket.assigns

    with %{my_turn: true, version: version} <- game,
         {:ok, ^version} <- parse_int(params["version"]),
         {:ok, index} <- parse_int(params["rack_index"]),
         true <- index >= 0 and index < length(game.rack),
         {:ok, pos} <- parse_int(params["destination"]),
         true <- pos in 0..120,
         nil <- tile_at(game, draft, pos),
         {:ok, %{my_turn: true, version: ^version}} <- Games.snapshot(code, token) do
      {:noreply, drop_tile(socket, draft, params, pos, index)}
    else
      _ -> {:noreply, socket}
    end
  end

  def handle_event("drop_tile", _params, socket), do: {:noreply, socket}

  def handle_event("clear", _params, socket) do
    {:noreply,
     socket
     |> clear_draft_sound()
     |> assign(draft: %{}, selected: [])
     |> clear_activity()
     |> clear_flash(:error)}
  end

  def handle_event("commit", _params, socket) do
    placements =
      Enum.map(socket.assigns.draft, fn {pos, index} -> %{"pos" => pos, "rack_index" => index} end)

    case Games.place(socket.assigns.code, socket.assigns.token, placements) do
      {:error, _reason} = error -> socket |> play_sound(:error) |> apply_move(error)
      result -> apply_move(socket, result)
    end
  end

  def handle_event("pass", _params, socket) do
    apply_move(socket, Games.pass(socket.assigns.code, socket.assigns.token))
  end

  def handle_event("exchange", _params, socket) do
    indices = socket.assigns.selected

    if indices == [] or map_size(socket.assigns.draft) > 0 do
      {:noreply,
       put_flash(socket, :error, "Selecciona las letras que quieras cambiar, sin colocarlas.")}
    else
      apply_move(socket, Games.exchange(socket.assigns.code, socket.assigns.token, indices))
    end
  end

  def handle_event("open_surrender", %{"version" => raw}, socket) do
    with %{status: status, version: version} when status in ["waiting", "playing"] <-
           socket.assigns.game,
         {:ok, ^version} <- parse_int(raw) do
      {:noreply, assign(socket, :surrender_version, version)}
    else
      _ -> {:noreply, socket}
    end
  end

  def handle_event("open_surrender", _params, socket), do: {:noreply, socket}

  def handle_event("cancel_surrender", _params, socket) do
    {:noreply, assign(socket, :surrender_version, nil)}
  end

  def handle_event("confirm_surrender", params, socket) do
    %{code: code, token: token, surrender_version: version} = socket.assigns

    case parse_int(params["version"]) do
      {:ok, ^version} ->
        socket
        |> assign(:surrender_version, nil)
        |> apply_move(Games.surrender(code, token, version))

      _ ->
        {:noreply, socket}
    end
  end

  @impl true
  def handle_info(:game_updated, socket) do
    case Games.snapshot(socket.assigns.code, socket.assigns.token) do
      {:ok, game} ->
        {:noreply,
         socket
         |> apply_snapshot(game)
         |> assign(player_presence: Games.player_presence(socket.assigns.code))
         |> clear_flash(:error)}

      _ ->
        {:noreply, socket}
    end
  end

  def handle_info(%Phoenix.Socket.Broadcast{event: "presence_diff"}, socket) do
    {:noreply, assign(socket, player_presence: Games.player_presence(socket.assigns.code))}
  end

  def handle_info({:timeout, timer, :clear_player_activity}, socket) do
    socket =
      if socket.assigns.activity_timer == timer, do: clear_activity(socket), else: socket

    {:noreply, socket}
  end

  def handle_info({:timeout, timer, :clear_move_feedback}, socket) do
    socket =
      if socket.assigns.move_feedback_timer == timer do
        assign(socket, move_feedback_timer: nil, highlighted_positions: [], turn_notice?: false)
      else
        socket
      end

    {:noreply, socket}
  end

  defp drop_tile(socket, draft, %{"source" => "rack"}, pos, index) do
    if rack_used?(draft, index), do: socket, else: place_from_rack(socket, draft, pos, index)
  end

  defp drop_tile(socket, draft, %{"source" => "board", "origin" => origin}, pos, index) do
    with {:ok, origin} <- parse_int(origin),
         ^index <- Map.get(draft, origin) do
      update_draft(socket, draft |> Map.delete(origin) |> Map.put(pos, index))
    else
      _ -> socket
    end
  end

  defp drop_tile(socket, _draft, _params, _pos, _index), do: socket

  defp place_from_rack(socket, draft, pos, index) do
    socket
    |> assign(selected: List.delete(socket.assigns.selected, index))
    |> update_draft(Map.put(draft, pos, index))
  end

  defp update_draft(socket, draft, effect \\ :tile) do
    socket
    |> assign(draft: draft)
    |> show_activity(:moving)
    |> clear_flash(:error)
    |> play_sound(effect)
  end

  defp clear_draft_sound(%{assigns: %{draft: draft}} = socket) when map_size(draft) > 0,
    do: play_sound(socket, :remove)

  defp clear_draft_sound(socket), do: socket

  defp play_sound(socket, effect), do: push_event(socket, "board-sound", %{effect: effect})

  defp apply_snapshot(%{assigns: %{game: previous}} = socket, game)
       when game.version > previous.version do
    positions = if game.result, do: [], else: game.last["positions"] || []

    turn_notice? =
      game.mode == "duo" and game.my_turn and previous.status == "playing" and
        game.last["by"] != socket.assigns.token

    if timer = socket.assigns.move_feedback_timer, do: Process.cancel_timer(timer)

    timer =
      if positions != [] or turn_notice? do
        :erlang.start_timer(@move_feedback_timeout_ms, self(), :clear_move_feedback)
      end

    socket
    |> assign(
      game: game,
      surrender_version: nil,
      draft: %{},
      selected: [],
      move_feedback_timer: timer,
      highlighted_positions: positions,
      turn_notice?: turn_notice?
    )
    |> clear_activity()
    |> play_move_sound(previous, turn_notice?)
  end

  defp apply_snapshot(socket, _game), do: socket

  defp play_move_sound(socket, _previous, true), do: play_sound(socket, :turn)

  defp play_move_sound(%{assigns: %{game: game, token: token}} = socket, previous, false) do
    with "playing" <- previous.status,
         nil <- game.result,
         %{"by" => ^token} = move <- game.last do
      case move do
        %{"positions" => [_ | _]} -> play_sound(socket, :word)
        %{"words" => ["PASÓ"]} -> play_sound(socket, :pass)
        %{"words" => ["CAMBIÓ " <> _]} -> play_sound(socket, :exchange)
        _ -> socket
      end
    else
      _ -> socket
    end
  end

  defp show_activity(%{assigns: %{game: %{mode: "duo", version: version}}} = socket, kind) do
    activity = {version, kind}
    cancel_activity_timer(socket)

    if socket.assigns.activity != activity, do: update_activity_presence(socket, activity)

    timer = :erlang.start_timer(@activity_timeout_ms, self(), :clear_player_activity)
    assign(socket, activity: activity, activity_timer: timer)
  end

  defp show_activity(socket, _kind), do: socket

  defp clear_activity(%{assigns: %{activity: nil}} = socket), do: socket

  defp clear_activity(socket) do
    cancel_activity_timer(socket)
    update_activity_presence(socket, nil)
    assign(socket, activity: nil, activity_timer: nil)
  end

  defp cancel_activity_timer(socket) do
    if timer = socket.assigns.activity_timer, do: Process.cancel_timer(timer)
  end

  defp update_activity_presence(socket, activity) do
    %{code: code, token: token} = socket.assigns
    Presence.update(self(), Games.presence_topic(code), token, &Map.put(&1, :activity, activity))
  end

  defp activity_message(:choosing), do: "Revolviendo el abecedario…"
  defp activity_message(:moving), do: "Sirviendo una palabra…"
  defp activity_message(_), do: nil

  defp apply_move(socket, {:ok, game}) do
    {:noreply,
     socket
     |> apply_snapshot(game)
     |> clear_flash()}
  end

  defp apply_move(socket, {:error, reason}), do: {:noreply, put_flash(socket, :error, reason)}

  defp parse_int(value) when is_binary(value) do
    case Integer.parse(value) do
      {number, ""} -> {:ok, number}
      _ -> {:error, :invalid}
    end
  end

  defp parse_int(_), do: {:error, :invalid}

  defp tile_at(game, draft, index) do
    case Map.fetch(draft, index) do
      {:ok, rack_index} ->
        Enum.at(game.rack, rack_index)

      :error ->
        case Enum.at(game.board, index) do
          nil -> nil
          tile -> tile["letter"]
        end
    end
  end

  defp rack_used?(draft, index), do: Enum.any?(draft, fn {_pos, rack_i} -> rack_i == index end)

  defp preview_state(_game, draft) when map_size(draft) == 0, do: %{kind: :empty}
  defp preview_state(nil, _draft), do: %{kind: :empty}

  defp preview_state(game, draft) do
    placements =
      Enum.map(draft, fn {pos, i} ->
        {pos, %{"letter" => Enum.at(game.rack, i)}}
      end)

    case Rules.evaluate(game.board, placements) do
      {:ok, result} ->
        %{kind: :valid, words: result.words, score: result.score}

      {:error, reason} ->
        letters =
          draft
          |> Enum.sort_by(fn {pos, _} -> pos end)
          |> Enum.map_join("", fn {_pos, i} -> Enum.at(game.rack, i) end)

        %{kind: :invalid, letters: letters, reason: reason}
    end
  end

  defp bonus_class(pos) do
    case Rules.bonus(pos) do
      "TW" -> "bonus-tw"
      "DW" -> "bonus-dw"
      "TL" -> "bonus-tl"
      "DL" -> "bonus-dl"
      nil -> ""
    end
  end

  defp bonus_label(pos) do
    case Rules.bonus(pos) do
      "TW" -> "3P"
      "DW" -> if(pos == Rules.center(), do: "★", else: "2P")
      "TL" -> "3L"
      "DL" -> "2L"
      nil -> ""
    end
  end

  defp cell_label(nil, pos, _), do: "Casilla #{pos + 1}: #{bonus_label(pos)}"

  defp cell_label(letter, pos, provisional),
    do: "Casilla #{pos + 1}: #{letter}#{if provisional, do: " (sin confirmar)", else: ""}"

  defp game_result_dialog(assigns) do
    assigns =
      assign(assigns,
        standings: result_standings(assigns.game),
        tiles: Enum.count(assigns.game.board, &(not is_nil(&1)))
      )

    ~H"""
    <dialog
      id="game-result-dialog"
      class="game-result-dialog"
      phx-hook="GameResultDialog"
      phx-update="ignore"
      aria-labelledby="game-result-title"
      aria-describedby="game-result-detail"
    >
      <div class="game-result-header">
        <span class="game-result-trophy" aria-hidden="true"></span>
        <h2 id="game-result-title">Fin de la partida</h2>
        <p id="game-result-detail">{result_label(@game)}</p>
      </div>
      <ol id="game-result-standings" class="game-result-standings">
        <%= for {player, outcome} <- @standings do %>
          <li id={"game-result-seat-#{player.seat}"} data-outcome={outcome} class="game-result-player">
            <div>
              <span class="game-result-caption">{outcome_label(outcome)}</span>
              <strong>{player.name}</strong>
              <span :if={player.me} class="game-result-you">Tú</span>
            </div>
            <span class="game-result-score">
              <strong>{player.score}</strong>
              <span>puntos</span>
            </span>
          </li>
        <% end %>
      </ol>
      <dl class="game-result-stats">
        <div>
          <dt>{highlight_label(@game.highlight)}</dt>
          <%= if @game.highlight do %>
            <dd id="game-result-highlight">
              <strong>{@game.highlight.label}</strong>
              <span>+{@game.highlight.points} puntos</span>
            </dd>
          <% else %>
            <dd id="game-result-highlight">{if(@tiles == 0, do: "Sin palabras jugadas", else: "Sin registro disponible")}</dd>
          <% end %>
        </div>
        <div>
          <dt>Fichas en el tablero</dt>
          <dd id="game-result-tiles"><strong>{@tiles}</strong></dd>
        </div>
      </dl>
      <footer class="game-result-actions">
        <button type="button" id="game-result-close" class="pixel-button secondary" autofocus>
          Volver al tablero
        </button>
        <a href="/" class="pixel-button primary">Ir al inicio</a>
      </footer>
    </dialog>
    """
  end

  defp result_standings(%{players: [player]}), do: [{player, :score}]

  defp result_standings(%{result: %{"winner_seat" => seat}, players: players})
       when is_integer(seat) do
    {winning, losing} = Enum.split_with(players, &(&1.seat == seat))
    Enum.map(winning, &{&1, :winner}) ++ Enum.map(losing, &{&1, :loser})
  end

  defp result_standings(%{players: players}) do
    case Enum.sort_by(players, & &1.score, :desc) do
      [first, second] when first.score == second.score -> [{first, :tie}, {second, :tie}]
      [first, second] -> [{first, :winner}, {second, :loser}]
    end
  end

  defp outcome_label(:winner), do: "Ganador"
  defp outcome_label(:loser), do: "Perdedor"
  defp outcome_label(:tie), do: "Empate"
  defp outcome_label(:score), do: "Puntuación final"

  defp highlight_label(%{kind: :move}), do: "Mejor jugada registrada"
  defp highlight_label(_highlight), do: "Palabra con más puntos"

  defp surrender_consequence(%{status: "waiting"}),
    do: "La sala se cerrará y el enlace dejará de admitir jugadores."

  defp surrender_consequence(%{mode: "solo"}),
    do: "La práctica terminará y conservarás los puntos que llevas."

  defp surrender_consequence(_game), do: "El duelo terminará y ganará tu rival."

  defp result_label(%{result: %{"reason" => "surrender", "winner_seat" => winner}} = game)
       when is_integer(winner) do
    %{name: surrendering} = Enum.at(game.players, game.result["by_seat"])
    %{name: winning} = Enum.at(game.players, winner)
    "#{surrendering} se rindió. Gana #{winning}."
  end

  defp result_label(%{mode: "solo", players: [player]}) do
    points = if player.score == 1, do: "punto", else: "puntos"
    "Práctica terminada con #{player.score} #{points}."
  end

  defp result_label(%{result: %{"reason" => "surrender"}}),
    do: "El anfitrión cerró la sala."

  defp result_label(game), do: "PARTIDA TERMINADA · #{winner_label(game)}"

  defp winner_label(game) do
    case result_standings(game) do
      [{player, :winner} | _] -> "GANA #{String.upcase(player.name)}"
      _ -> "EMPATE"
    end
  end
end
