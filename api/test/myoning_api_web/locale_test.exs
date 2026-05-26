defmodule MyoningApiWeb.LocaleTest do
  @moduledoc """
  Locale negotiation: Spanish by default (CL launch), English when the browser
  asks (Accept-Language) or via an explicit ?lang= switch, and the choice is
  remembered in the session so it survives navigation.
  """
  use MyoningApiWeb.ConnCase

  alias MyoningApi.Factory

  describe "Vitrina rendering" do
    test "defaults to Spanish when nothing is negotiated", %{conn: conn} do
      {:ok, _v, html} = live(conn, ~p"/")
      assert html =~ "¿Qué está horneando tu barrio?"
      assert html =~ "Mis pedidos"
    end

    test "renders English when the browser asks for it (Accept-Language)", %{conn: conn} do
      conn = put_req_header(conn, "accept-language", "en-US,en;q=0.9")
      {:ok, _v, html} = live(conn, ~p"/")
      assert html =~ "What&#39;s your neighborhood baking?"
      assert html =~ "My orders"
      refute html =~ "¿Qué está horneando tu barrio?"
    end

    test "an explicit ?lang=en switch wins, even over a Spanish browser", %{conn: conn} do
      conn = put_req_header(conn, "accept-language", "es-CL,es;q=0.9")
      {:ok, _v, html} = live(conn, "/?lang=en")
      assert html =~ "What&#39;s your neighborhood baking?"
    end
  end

  describe "store page (buyer storefront screen)" do
    test "renders English chrome but keeps owner content verbatim", %{conn: conn} do
      store = Factory.insert_store(%{name: "Tía Eli", slug: "te-#{Factory.uniq()}", tier: "silver"})
      conn = put_req_header(conn, "accept-language", "en-US,en;q=0.9")
      {:ok, _v, html} = live(conn, ~p"/#{store.slug}")

      # UI chrome translated (tabs + watermark)…
      assert html =~ "Products"
      assert html =~ "About"
      assert html =~ "Made with"
      # …owner data (store name) is never translated.
      assert html =~ "Tía Eli"
    end
  end

  describe "admin login (controller-rendered, not LiveView)" do
    test "follows Accept-Language: en", %{conn: conn} do
      html = conn |> put_req_header("accept-language", "en") |> get(~p"/admin/login") |> html_response(200)
      assert html =~ "Enter your store"
      assert html =~ "Send code"
    end

    test "defaults to Spanish", %{conn: conn} do
      html = conn |> get(~p"/admin/login") |> html_response(200)
      assert html =~ "Entra a tu tienda"
    end
  end

  describe "negotiation plug" do
    test "remembers the negotiated locale in the session" do
      conn =
        Plug.Test.conn(:get, "/?lang=en")
        |> Plug.Test.init_test_session(%{})
        |> MyoningApiWeb.Locale.call([])

      assert Plug.Conn.get_session(conn, "locale") == "en"
    end

    test "falls back to es for unsupported languages" do
      conn =
        Plug.Test.conn(:get, "/")
        |> Plug.Test.init_test_session(%{})
        |> Plug.Conn.put_req_header("accept-language", "fr-FR,fr;q=0.9")
        |> MyoningApiWeb.Locale.call([])

      assert Plug.Conn.get_session(conn, "locale") == "es"
    end
  end
end
