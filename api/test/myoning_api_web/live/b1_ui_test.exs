defmodule MyoningApiWeb.B1UiTest do
  @moduledoc """
  LiveView tests for feature block B1:
    (b) pause store — buyer banners + blocked cards + admin toggle,
    (c) owner-editable variants + pickup slots — editor gating by plan tier,
        and a buyer-side render of a variant created through the owner path.
  """
  use MyoningApiWeb.ConnCase

  alias MyoningApi.{Cart, Factory, Owner, Repo}
  alias MyoningApi.Storefront.Store

  defp buyer_conn(conn, token), do: Plug.Test.init_test_session(conn, %{"cart_token" => token})
  defp token, do: "buyer-#{System.unique_integer([:positive])}"

  # ---- (b) pause: admin toggle ----------------------------------------

  describe "SettingsLive pause toggle" do
    setup %{conn: conn} do
      owner = Factory.insert_owner()
      store = Factory.insert_store(%{name: "Tienda Pausa", slug: "ps-#{Factory.uniq()}", owner_id: owner.id})
      {conn, _owner} = log_in_owner_session(conn, owner)
      %{conn: conn, store: store}
    end

    test "pausing flips the flag and flashes; reactivating restores it", %{conn: conn, store: store} do
      {:ok, view, html} = live(conn, ~p"/admin/#{store.slug}/settings")
      assert html =~ "Pausar tienda"

      html = view |> element("button[phx-click='toggle-paused']") |> render_click()
      assert html =~ "Tienda en pausa"
      assert Repo.get!(Store, store.id).is_paused

      # The button is now the reactivate one.
      html = view |> element("button[phx-click='toggle-paused']") |> render_click()
      assert html =~ "Tienda reactivada"
      refute Repo.get!(Store, store.id).is_paused
    end
  end

  # ---- (b) pause: buyer surfaces --------------------------------------

  describe "paused store on the buyer side" do
    setup do
      store = Factory.insert_store(%{name: "Velas Aura", slug: "va-#{Factory.uniq()}", is_paused: true})
      product = Factory.insert_product(store, %{name: "Vela de cera", price: 5000})
      %{store: store, product: product}
    end

    test "StorefrontLive shows the paused banner and non-tappable cards", %{conn: conn, store: store, product: product} do
      {:ok, _view, html} = live(conn, ~p"/#{store.slug}")

      assert html =~ "Esta tienda está en pausa"
      # The product still appears…
      assert html =~ product.name
      # …but it is NOT a link to the product detail (blocked while paused).
      refute html =~ ~s(href="/#{store.slug}/p/#{product.id}")
    end

    test "ProductLive shows the paused message and no add button", %{conn: conn, store: store, product: product} do
      {:ok, _view, html} = live(conn, ~p"/#{store.slug}/p/#{product.id}")

      assert html =~ "Esta tienda está en pausa"
      refute html =~ "Agregar al carrito"
    end

    test "CartLive shows the paused banner and NO WhatsApp anchor", %{conn: conn, store: store, product: product} do
      tok = token()
      Cart.add(tok, store.id, cart_item(product, 2))
      conn = buyer_conn(conn, tok)

      {:ok, _view, html} = live(conn, ~p"/#{store.slug}/cart")

      assert html =~ "Esta tienda está en pausa"
      refute html =~ "Pedir por WhatsApp"
      refute html =~ ~s(id="wa-order")
    end
  end

  # ---- (c) variants + slots: editor gating ----------------------------

  describe "ProductsLive editor variant sections" do
    setup %{conn: conn} do
      owner = Factory.insert_owner()
      {conn, _owner} = log_in_owner_session(conn, owner)
      %{conn: conn, owner: owner}
    end

    test "a gold store sees the Variantes + Horarios sections in the editor", %{conn: conn, owner: owner} do
      store = Factory.insert_store(%{slug: "g-#{Factory.uniq()}", owner_id: owner.id, tier: "gold"})
      {:ok, view, _} = live(conn, ~p"/admin/#{store.slug}/products")

      html = view |> element("button", "Nuevo producto") |> render_click()

      assert html =~ "Variantes"
      assert html =~ "+ Agregar variante"
      assert html =~ "Horarios de retiro"
      assert html =~ "+ Agregar horario"
      refute html =~ "disponibles en los planes Gold y Diamond"
    end

    test "a silver store sees the upgrade hint, not the sections", %{conn: conn, owner: owner} do
      store = Factory.insert_store(%{slug: "s-#{Factory.uniq()}", owner_id: owner.id, tier: "silver"})
      {:ok, view, _} = live(conn, ~p"/admin/#{store.slug}/products")

      html = view |> element("button", "Nuevo producto") |> render_click()

      assert html =~ "disponibles en los planes Gold y Diamond"
      refute html =~ "+ Agregar variante"
      refute html =~ "+ Agregar horario"
    end
  end

  # ---- (c) variants: buyer render of an owner-created variant ----------

  describe "buyer sees a variant created through the owner path" do
    test "ProductLive renders a variant added via Owner.update_product", %{conn: conn} do
      owner = Factory.insert_owner()
      store = Factory.insert_store(%{slug: "gv-#{Factory.uniq()}", owner_id: owner.id, tier: "gold"})
      {:ok, product} = Owner.create_product(store, %{"name" => "Torta", "price" => "20000"})

      {:ok, _} =
        Owner.update_product(store, product.id, %{
          "name" => "Torta",
          "price" => "20000",
          "variants" => %{"0" => %{"name" => "20 porciones", "price_delta" => "8000", "in_stock" => "true"}},
          "variants_sort" => ["0"]
        })

      {:ok, _view, html} = live(conn, ~p"/#{store.slug}/p/#{product.id}")
      assert html =~ "20 porciones"
      # The +$8.000 delta surfaces on the variant chip.
      assert html =~ "8.000"
    end
  end

  # A Cart item map built from a real product (matches MyoningApi.Cart's shape).
  defp cart_item(product, qty) do
    %{
      key: product.id,
      product_id: product.id,
      name: product.name,
      price: product.price,
      qty: qty,
      variant_id: nil,
      variant_name: nil,
      price_delta: 0,
      slot_label: nil
    }
  end
end
