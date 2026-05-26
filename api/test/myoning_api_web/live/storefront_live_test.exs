defmodule MyoningApiWeb.StorefrontLiveTest do
  @moduledoc """
  End-to-end smoke tests for the buyer storefront, driven through real
  LiveView actions (mount, click, navigate). These exercise the whole flow a
  neighbor goes through: Vitrina -> tienda -> producto -> WhatsApp.
  """
  use MyoningApiWeb.ConnCase

  alias MyoningApi.Factory

  setup do
    store =
      Factory.insert_store(%{
        name: "Tortas de Prueba",
        slug: "tortas-de-prueba",
        description: "Tortas caseras de prueba",
        whatsapp_phone: "+56912345678",
        rating: Decimal.new("4.8"),
        sales_count: 142,
        years_active: 3,
        city: "Providencia",
        building: "Edificio Los Cuentos",
        bio: "Horneo desde mi depto hace años.",
        policy: "Encargos con 24h de anticipación.",
        opening_days: ["Viernes", "Sábado"],
        pickup_hours: "17:00–19:00"
      })

    available =
      Factory.insert_product(store, %{
        name: "Tres leches de chocolate",
        price: 18_000,
        status: "available",
        position: 0
      })

    soldout =
      Factory.insert_product(store, %{
        name: "Lemon pie",
        price: 12_000,
        status: "soldout",
        position: 1
      })

    Factory.insert_review(store, %{author_name: "Camila Rojas", text: "Increíble, la mejor torta del edificio."})

    %{store: store, available: available, soldout: soldout}
  end

  describe "Vitrina (/stores)" do
    test "lists published stores", %{conn: conn, store: store} do
      {:ok, _view, html} = live(conn, ~p"/stores")
      assert html =~ store.name
    end

    test "directory links to each store", %{conn: conn, store: store} do
      {:ok, _view, html} = live(conn, ~p"/stores")
      assert html =~ ~s|href="/#{store.slug}"|
      assert html =~ "ventas"
    end
  end

  describe "Tienda (/:slug)" do
    test "renders header, products, and switches tabs", %{conn: conn, store: store, available: p, soldout: s} do
      {:ok, view, html} = live(conn, ~p"/#{store.slug}")

      # Header
      assert html =~ store.name
      assert html =~ "142 ventas"
      assert html =~ "4.8"
      # Products tab (default)
      assert html =~ p.name
      assert html =~ "$18.000"
      # Soldout product is shown but flagged
      assert html =~ s.name
      assert html =~ "Agotado"

      # Switch to Reseñas -> the review text appears
      reviews_html = view |> element("button", "Reseñas") |> render_click()
      assert reviews_html =~ "Increíble, la mejor torta"

      # Switch to Sobre -> bio + policy appear
      about_html = view |> element("button", "Sobre") |> render_click()
      assert about_html =~ store.bio
      assert about_html =~ "Encargos con 24h"
    end

    test "header shows the store photo when set", %{conn: conn} do
      store = Factory.insert_store(%{slug: "imgstore-#{Factory.uniq()}", image_url: "/uploads/store-logo.jpg"})
      {:ok, _view, html} = live(conn, ~p"/#{store.slug}")
      assert html =~ "/uploads/store-logo.jpg"
    end

    test "unknown slug redirects to the Vitrina", %{conn: conn} do
      assert {:error, {:live_redirect, %{to: "/stores"}}} = live(conn, "/no-existe-jamas-2026")
    end
  end

  describe "Producto (/:slug/p/:id)" do
    test "shows the detail with add-to-cart", %{conn: conn, store: store, available: p} do
      {:ok, _view, html} = live(conn, ~p"/#{store.slug}/p/#{p.id}")

      assert html =~ p.name
      assert html =~ "$18.000"
      assert html =~ "Agregar al carrito"
    end

    test "unknown product id redirects back to the store", %{conn: conn, store: store} do
      assert {:error, {:live_redirect, %{to: "/" <> _}}} =
               live(conn, ~p"/#{store.slug}/p/00000000-0000-0000-0000-000000000000")
    end
  end

  describe "Carrito (/:slug/cart)" do
    setup %{conn: conn} do
      token = "test-cart-#{System.unique_integer([:positive])}"
      %{conn: Plug.Test.init_test_session(conn, %{"cart_token" => token})}
    end

    test "add a product, then it appears in the cart with a WhatsApp order link",
         %{conn: conn, store: store, available: p} do
      # Add to cart from the product page
      {:ok, view, _} = live(conn, ~p"/#{store.slug}/p/#{p.id}")
      view |> element("button", "Agregar al carrito") |> render_click()

      # The storefront now shows the cart CTA
      {:ok, _store_view, store_html} = live(conn, ~p"/#{store.slug}")
      assert store_html =~ "Ver carrito"

      # The cart lists the item and offers a WhatsApp order (store phone, no override in test)
      {:ok, _cart_view, cart_html} = live(conn, ~p"/#{store.slug}/cart")
      assert cart_html =~ p.name
      assert cart_html =~ "Pedir por WhatsApp"
      assert cart_html =~ "wa.me/56912345678"
    end

    test "empty cart shows a friendly message", %{conn: conn, store: store} do
      {:ok, _view, html} = live(conn, ~p"/#{store.slug}/cart")
      assert html =~ "Tu carrito está vacío"
    end
  end

  describe "freshness + API health" do
    test "storefront HTML is served no-store", %{conn: conn} do
      conn = get(conn, ~p"/stores")
      assert "no-store" in get_resp_header(conn, "cache-control")
    end

    test "the JSON API health endpoint still answers", %{conn: conn} do
      conn = get(conn, ~p"/health")
      assert json_response(conn, 200)
    end
  end
end
