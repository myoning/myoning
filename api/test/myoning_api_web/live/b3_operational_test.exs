defmodule MyoningApiWeb.B3OperationalTest do
  @moduledoc """
  Feature block B3 — three operational improvements:
    1. Customer name on orders (cart input → DB → admin display → WhatsApp message)
    2. Order status filter in admin OrdersLive
    3. Product reordering via Owner.move_product/3 and ProductsLive buttons
  """
  use MyoningApiWeb.ConnCase

  alias MyoningApi.{Cart, Factory, Orders, Owner}

  # -----------------------------------------------------------------------
  # Helpers
  # -----------------------------------------------------------------------

  defp buyer_conn(conn, token),
    do: Plug.Test.init_test_session(conn, %{"cart_token" => token})

  defp token, do: "buyer-#{System.unique_integer([:positive])}"

  defp cart_item(name, price, qty \\ 1) do
    %{
      key: name,
      product_id: Ecto.UUID.generate(),
      name: name,
      price: price,
      qty: qty,
      variant_id: nil,
      variant_name: nil,
      price_delta: 0,
      slot_label: nil
    }
  end

  # -----------------------------------------------------------------------
  # 1. Customer name on orders
  # -----------------------------------------------------------------------

  describe "customer name — cart input" do
    setup do
      store =
        Factory.insert_store(%{
          name: "Repostería Test",
          slug: "rp-#{Factory.uniq()}",
          whatsapp_phone: "+56900000001"
        })

      %{store: store}
    end

    test "cart page renders the customer_name input inside the note form", %{conn: conn, store: store} do
      tok = token()
      product = Factory.insert_product(store, %{name: "Torta", price: 15_000})
      Cart.add(tok, store.id, cart_item(product.id, 15_000))
      conn = buyer_conn(conn, tok)

      {:ok, _view, html} = live(conn, ~p"/#{store.slug}/cart")
      assert html =~ ~s(name="customer_name")
      assert html =~ "Tu nombre (para el pedido)"
    end

    test "Orders.create_from_cart persists trimmed customer_name", %{store: store} do
      {:ok, order} =
        Orders.create_from_cart(store, token(), [cart_item("Pan", 1000)],
          customer_name: "  María José  "
        )

      assert order.customer_name == "María José"
    end

    test "blank or whitespace-only customer_name stores nil", %{store: store} do
      {:ok, o1} =
        Orders.create_from_cart(store, token(), [cart_item("Pan", 1000)], customer_name: "   ")

      {:ok, o2} =
        Orders.create_from_cart(store, token(), [cart_item("Pan", 1000)], customer_name: "")

      {:ok, o3} = Orders.create_from_cart(store, token(), [cart_item("Pan", 1000)])

      assert is_nil(o1.customer_name)
      assert is_nil(o2.customer_name)
      assert is_nil(o3.customer_name)
    end

    test "admin OrdersLive shows 👤 name when present", %{conn: conn, store: _store} do
      owner = Factory.insert_owner()
      store = Factory.insert_store(%{slug: "on-#{Factory.uniq()}", owner_id: owner.id})

      {:ok, _order} =
        Orders.create_from_cart(store, token(), [cart_item("Galleta", 800)],
          customer_name: "Pedro Alarcón"
        )

      {conn, _} = log_in_owner_session(conn, owner)
      {:ok, _view, html} = live(conn, ~p"/admin/#{store.slug}/orders")
      assert html =~ "👤"
      assert html =~ "Pedro Alarcón"
    end

    test "admin OrdersLive does NOT show 👤 span when customer_name is nil", %{conn: conn, store: _store} do
      owner = Factory.insert_owner()
      store = Factory.insert_store(%{slug: "nn-#{Factory.uniq()}", owner_id: owner.id})

      {:ok, _order} =
        Orders.create_from_cart(store, token(), [cart_item("Galleta", 800)])

      {conn, _} = log_in_owner_session(conn, owner)
      {:ok, _view, html} = live(conn, ~p"/admin/#{store.slug}/orders")
      # 👤 should not appear when name is nil
      refute html =~ "👤"
    end

    test "WhatsApp message includes 'Soy {name}.' line when customer_name present", %{conn: conn, store: store} do
      tok = token()
      product = Factory.insert_product(store, %{name: "Empanada", price: 2000})
      Cart.add(tok, store.id, %{
        key: product.id,
        product_id: product.id,
        name: product.name,
        price: product.price,
        qty: 1,
        variant_id: nil,
        variant_name: nil,
        price_delta: 0,
        slot_label: nil
      })
      conn = buyer_conn(conn, tok)

      # The wa-order link should encode "Soy " after the "note" event fires.
      # We test the helper indirectly via the rendered href.
      {:ok, view, _html} = live(conn, ~p"/#{store.slug}/cart")
      render_hook(view, "note", %{"customer_name" => "Sofía", "note" => ""})
      html = render(view)
      # The wa.me href URL-encodes "Soy Sofía."
      assert html =~ "Soy"
      assert html =~ "Sof"
    end

    test "WhatsApp message omits Soy line when customer_name is blank", %{conn: conn, store: store} do
      tok = token()
      product = Factory.insert_product(store, %{name: "Empanada", price: 2000})
      Cart.add(tok, store.id, %{
        key: product.id,
        product_id: product.id,
        name: product.name,
        price: product.price,
        qty: 1,
        variant_id: nil,
        variant_name: nil,
        price_delta: 0,
        slot_label: nil
      })
      conn = buyer_conn(conn, tok)

      {:ok, view, _html} = live(conn, ~p"/#{store.slug}/cart")
      render_hook(view, "note", %{"customer_name" => "", "note" => ""})
      html = render(view)
      # "Soy" should not appear in the href
      refute html =~ "Soy%20"
      refute html =~ "Soy+"
    end
  end

  # -----------------------------------------------------------------------
  # 2. Order status filter
  # -----------------------------------------------------------------------

  describe "Orders.list_for_store status filter" do
    setup do
      store = Factory.insert_store(%{slug: "sf-#{Factory.uniq()}"})
      %{store: store}
    end

    test "no filter returns all orders", %{store: store} do
      {:ok, _} = Orders.create_from_cart(store, token(), [cart_item("A", 100)])
      {:ok, o2} = Orders.create_from_cart(store, token(), [cart_item("B", 200)])
      Orders.update_status(store, o2.id, "ready")

      all = Orders.list_for_store(store)
      assert length(all) == 2
    end

    test "status: binary filters to that status only", %{store: store} do
      {:ok, _} = Orders.create_from_cart(store, token(), [cart_item("A", 100)])
      {:ok, o2} = Orders.create_from_cart(store, token(), [cart_item("B", 200)])
      Orders.update_status(store, o2.id, "ready")

      ready_only = Orders.list_for_store(store, status: "ready")
      assert length(ready_only) == 1
      assert hd(ready_only).status == "ready"
    end

    test "status: nil returns all orders", %{store: store} do
      {:ok, _} = Orders.create_from_cart(store, token(), [cart_item("A", 100)])
      {:ok, _} = Orders.create_from_cart(store, token(), [cart_item("B", 200)])

      assert length(Orders.list_for_store(store, status: nil)) == 2
    end
  end

  describe "admin OrdersLive filter chips" do
    setup %{conn: conn} do
      owner = Factory.insert_owner()
      store = Factory.insert_store(%{slug: "fc-#{Factory.uniq()}", owner_id: owner.id})

      {:ok, _} = Orders.create_from_cart(store, token(), [cart_item("Pan", 1000)])
      {:ok, o2} = Orders.create_from_cart(store, token(), [cart_item("Torta", 2000)])
      {:ok, _} = Orders.update_status(store, o2.id, "ready")

      {conn, _} = log_in_owner_session(conn, owner)
      %{conn: conn, store: store}
    end

    test "Todos chip is active by default and shows all orders", %{conn: conn, store: store} do
      {:ok, _view, html} = live(conn, ~p"/admin/#{store.slug}/orders")
      # Both items should be shown
      assert html =~ "Pan"
      assert html =~ "Torta"
      # "Todos" chip rendered
      assert html =~ "Todos"
    end

    test "clicking a status chip filters the list", %{conn: conn, store: store} do
      {:ok, view, _html} = live(conn, ~p"/admin/#{store.slug}/orders")

      html =
        view
        |> element("button[phx-click='filter'][phx-value-status='ready']")
        |> render_click()

      assert html =~ "Torta"
      refute html =~ "Pan"
    end

    test "clicking Todos chip restores all orders", %{conn: conn, store: store} do
      {:ok, view, _html} = live(conn, ~p"/admin/#{store.slug}/orders")

      view |> element("button[phx-click='filter'][phx-value-status='ready']") |> render_click()
      html = view |> element("button[phx-click='filter'][phx-value-status='']") |> render_click()

      assert html =~ "Pan"
      assert html =~ "Torta"
    end

    test "PubSub reload keeps the active filter", %{conn: conn, store: store} do
      {:ok, view, _} = live(conn, ~p"/admin/#{store.slug}/orders")

      # Apply a filter
      view |> element("button[phx-click='filter'][phx-value-status='ready']") |> render_click()

      # Simulate a PubSub event (order changed elsewhere)
      send(view.pid, {:order_changed, "some-id"})
      html = render(view)

      # Should still show only "ready" orders (Torta), not "pending" (Pan)
      assert html =~ "Torta"
      refute html =~ "Pan"
    end
  end

  # -----------------------------------------------------------------------
  # 3. Product reordering
  # -----------------------------------------------------------------------

  describe "Owner.move_product/3" do
    setup do
      owner = Factory.insert_owner()
      store = Factory.insert_store(%{slug: "mv-#{Factory.uniq()}", owner_id: owner.id})
      %{owner: owner, store: store}
    end

    test "move middle product up flips it with the one above", %{store: store} do
      p1 = Factory.insert_product(store, %{name: "First", position: 0})
      p2 = Factory.insert_product(store, %{name: "Second", position: 1})
      p3 = Factory.insert_product(store, %{name: "Third", position: 2})

      assert {:ok, :moved} = Owner.move_product(store, p2.id, :up)

      [a, b, c] = Owner.list_products(store)
      assert a.id == p2.id
      assert b.id == p1.id
      assert c.id == p3.id
    end

    test "move middle product down flips it with the one below", %{store: store} do
      p1 = Factory.insert_product(store, %{name: "First", position: 0})
      p2 = Factory.insert_product(store, %{name: "Second", position: 1})
      p3 = Factory.insert_product(store, %{name: "Third", position: 2})

      assert {:ok, :moved} = Owner.move_product(store, p2.id, :down)

      [a, b, c] = Owner.list_products(store)
      assert a.id == p1.id
      assert b.id == p3.id
      assert c.id == p2.id
    end

    test "move first product up is a no-op", %{store: store} do
      p1 = Factory.insert_product(store, %{name: "First", position: 0})
      _p2 = Factory.insert_product(store, %{name: "Second", position: 1})

      assert {:error, :noop} = Owner.move_product(store, p1.id, :up)
    end

    test "move last product down is a no-op", %{store: store} do
      _p1 = Factory.insert_product(store, %{name: "First", position: 0})
      p2 = Factory.insert_product(store, %{name: "Second", position: 1})

      assert {:error, :noop} = Owner.move_product(store, p2.id, :down)
    end

    test "cross-store product id returns :not_found", %{store: store} do
      other_store = Factory.insert_store(%{slug: "oth-#{Factory.uniq()}"})
      other_product = Factory.insert_product(other_store, %{name: "Foreign"})

      assert {:error, :not_found} = Owner.move_product(store, other_product.id, :up)
    end

    test "handles all-zero positions by normalizing first, then swapping", %{store: store} do
      # position defaults to 0 — all three start equal
      p1 = Factory.insert_product(store, %{name: "Alpha"})
      p2 = Factory.insert_product(store, %{name: "Beta"})
      p3 = Factory.insert_product(store, %{name: "Gamma"})

      # Verify all start at 0
      [i1, i2, i3] = Owner.list_products(store)
      assert i1.position == 0
      assert i2.position == 0
      assert i3.position == 0

      # Move the second (Beta) up — should normalize then swap Beta and Alpha
      assert {:ok, :moved} = Owner.move_product(store, p2.id, :up)

      [a, b, c] = Owner.list_products(store)
      assert a.id == p2.id
      assert b.id == p1.id
      assert c.id == p3.id
    end

    test "order is persisted: list_products reflects the new order after move", %{store: store} do
      p1 = Factory.insert_product(store, %{name: "First", position: 0})
      _p2 = Factory.insert_product(store, %{name: "Second", position: 1})
      _p3 = Factory.insert_product(store, %{name: "Third", position: 2})

      {:ok, :moved} = Owner.move_product(store, p1.id, :down)

      # Re-fetch from DB (no cached assigns)
      names = Owner.list_products(store) |> Enum.map(& &1.name)
      assert names == ["Second", "First", "Third"]
    end
  end

  describe "ProductsLive reorder buttons" do
    setup %{conn: conn} do
      owner = Factory.insert_owner()
      store = Factory.insert_store(%{slug: "pb-#{Factory.uniq()}", owner_id: owner.id})
      {conn, _} = log_in_owner_session(conn, owner)
      %{conn: conn, store: store, owner: owner}
    end

    test "first product has no ↑ button, last has no ↓ button", %{conn: conn, store: store} do
      p1 = Factory.insert_product(store, %{name: "Alpha", position: 0})
      p2 = Factory.insert_product(store, %{name: "Beta", position: 1})

      {:ok, _view, html} = live(conn, ~p"/admin/#{store.slug}/products")

      # ↑ should appear for p2 (index 1) but not p1 (index 0, first)
      assert html =~ "phx-value-id=\"#{p2.id}\" phx-value-dir=\"up\""
      refute html =~ "phx-value-id=\"#{p1.id}\" phx-value-dir=\"up\""

      # ↓ should appear for p1 but not p2 (last)
      assert html =~ "phx-value-id=\"#{p1.id}\" phx-value-dir=\"down\""
      refute html =~ "phx-value-id=\"#{p2.id}\" phx-value-dir=\"down\""
    end

    test "clicking ↑ reorders the list", %{conn: conn, store: store} do
      _p1 = Factory.insert_product(store, %{name: "Alpha", position: 0})
      p2 = Factory.insert_product(store, %{name: "Beta", position: 1})

      {:ok, view, _} = live(conn, ~p"/admin/#{store.slug}/products")

      html =
        view
        |> element("button[phx-value-id='#{p2.id}'][phx-value-dir='up']")
        |> render_click()

      # After move, Beta should appear before Alpha
      beta_pos = :binary.match(html, "Beta") |> elem(0)
      alpha_pos = :binary.match(html, "Alpha") |> elem(0)
      assert beta_pos < alpha_pos
    end
  end
end
