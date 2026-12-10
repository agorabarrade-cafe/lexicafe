defmodule LexicafeWeb.InviteTest do
  use ExUnit.Case, async: false

  import Phoenix.ConnTest

  alias Ecto.Adapters.SQL.Sandbox
  alias Lexicafe.{Games, Repo}

  @endpoint LexicafeWeb.Endpoint

  setup do
    :ok = Sandbox.checkout(Repo)
    Sandbox.mode(Repo, {:shared, self()})
    :ok
  end

  test "una vista previa HTTP deja libre el lugar para la persona invitada" do
    assert {:ok, code} = Games.create("duo", "anfitrion")

    build_conn()
    |> Plug.Conn.put_req_header("user-agent", "WhatsApp")
    |> get("/s/#{code}")
    |> html_response(200)

    assert {:ok, %{status: "waiting"}} = Games.snapshot(code, "anfitrion")
    assert {:ok, %{status: "playing"}} = Games.join(code, "invitado")
    assert {:ok, %{status: "playing"}} = Games.join(code, "invitado")
    assert {:error, "La sala está completa."} = Games.join(code, "tercero")
  end
end
