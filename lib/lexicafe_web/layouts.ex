defmodule LexicafeWeb.Layouts do
  use Phoenix.Component

  alias LexicafeWeb.Endpoint

  def root(assigns) do
    {title, description} =
      case assigns.conn.path_info do
        ["s", _code] ->
          {"Lexicafé · Te invitaron a jugar",
           "Abre la sala y reta a quien te invitó en un duelo de palabras en español."}

        _ ->
          {"Lexicafé · Duelo de palabras",
           "Cruza palabras en español en un tablero de 8 bits. Juega a tu ritmo o invita a alguien a un duelo."}
      end

    assigns =
      assign(assigns,
        title: title,
        description: description,
        share_url: Endpoint.url() <> assigns.conn.request_path,
        share_image: Endpoint.static_url() <> "/assets/lexicafe-invitacion.jpg"
      )

    ~H"""
    <!DOCTYPE html>
    <html lang="es-MX" prefix="og: https://ogp.me/ns#">
      <head>
        <meta charset="utf-8" />
        <meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover" />
        <meta name="theme-color" content="#22170f" />
        <meta name="csrf-token" content={Plug.CSRFProtection.get_csrf_token()} />
        <title>{@title}</title>
        <meta name="description" content={@description} />
        <meta property="og:type" content="website" />
        <meta property="og:locale" content="es_MX" />
        <meta property="og:site_name" content="Lexicafé" />
        <meta property="og:title" content={@title} />
        <meta property="og:description" content={@description} />
        <meta property="og:url" content={@share_url} />
        <meta property="og:image" content={@share_image} />
        <meta
          :if={String.starts_with?(@share_image, "https://")}
          property="og:image:secure_url"
          content={@share_image}
        />
        <meta property="og:image:type" content="image/jpeg" />
        <meta property="og:image:width" content="1200" />
        <meta property="og:image:height" content="630" />
        <meta property="og:image:alt" content="Lexicafé en pixel art, con una taza de café y fichas de letras" />
        <link rel="stylesheet" href="/assets/style.css" />
        <script defer src="/assets/vendor/phoenix.min.js"></script>
        <script defer src="/assets/vendor/phoenix_live_view.min.js"></script>
        <script defer src="/assets/app.js"></script>
      </head>
      <body>{@inner_content}</body>
    </html>
    """
  end

  attr(:flash, :map)
  slot(:inner_block)

  def app(assigns) do
    assigns = assign_new(assigns, :inner_content, fn -> nil end)

    ~H"""
    <div class="app-shell">{@inner_content || render_slot(@inner_block)}</div>
    """
  end
end
