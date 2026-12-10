defmodule Lexicafe.Game.DictionaryTest do
  use ExUnit.Case, async: true
  alias Lexicafe.Game.Dictionary

  test "acepta café sin tilde e identifica la Ñ" do
    assert Dictionary.valid?("café")
    assert Dictionary.valid?("niño")
    refute Dictionary.normalized("niño") == Dictionary.normalized("nino")
    refute Dictionary.valid?("CAXWQXZ")
    assert Dictionary.size() > 1000
    if Dictionary.source() == :extended, do: assert(Dictionary.size() > 10000)
  end

  test "acepta español general y cafetero y rechaza entradas inglesas" do
    for word <- ~w(casa hola cuatro niño caracolillo preinfusión portafiltro catación) do
      assert Dictionary.valid?(word), "se esperaba aceptar #{word}"
    end

    for word <-
          ~w(hello coffee house world told brew blooming dripper french press batch water city Emily Marx) do
      refute Dictionary.valid?(word), "se esperaba rechazar #{word}"
    end

    if Dictionary.source() == :extended do
      assert Dictionary.valid?("resolvíamos")
      assert Dictionary.valid?("girasoles")
    end
  end
end
