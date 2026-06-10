defmodule MyoningApiWeb.OrdersTest do
  @moduledoc "Order recording on WhatsApp send, buyer history, and admin status."
  use MyoningApiWeb.ConnCase

  alias MyoningApi.{Cart, Factory, Orders, Repo}
  alias MyoningApi.Storefront.Order

  setup do
    store =
      Factory.insert_store(%{
        name: "Panadería",
        slug: "pan-#{Factory.uniq()}",
        whatsapp_phone: "+56911112222"
      })

    %{store: store}
  end

  describe "Orders context" do
    test "create_from_cart snapshots items + subtotal", %{store: store} do
      assert {:ok, order} =
               Orders.create_from_cart(store, "tok", [cart_item("Pan", 1500, 2)], note: "sin sal")

      order = Repo.preload(order, :items)
      assert order.subtotal == 3000
      assert order.status == "pending"
      assert order.note == "sin sal"
      assert [item] = order.items
      assert item.name == "Pan"
      assert item.qty == 2
      assert item.line_total == 3000
    end

    test "empty cart is a no-op", %{store: store} do
      assert {:error, :empty} = Orders.create_from_cart(store, "tok", [])
    end

    test "update_status only on the owner's store", %{store: store} do
      {:ok, order} = Orders.create_from_cart(store, "tok", [cart_item("Pan", 1000, 1)])
      other = Factory.insert_store(%{slug: "o-#{Factory.uniq()}"})

      assert {:error, :forbidden} = Orders.update_status(other, order.id, "ready")
      assert {:ok, updated} = Orders.update_status(store, order.id, "ready")
      assert updated.status == "ready"
    end

    test "awaiting_payment is a valid status", %{store: store} do
      {:ok, order} = Orders.create_from_cart(store, "tok-ap", [cart_item("Pan", 1000, 1)])
      assert {:ok, updated} = Orders.update_status(store, order.id, "awaiting_payment")
      assert updated.status == "awaiting_payment"
    end

    test "weird_transition? flags unusual changes only" do
      refute Order.weird_transition?("pending", "confirmed")
      refute Order.weird_transition?("confirmed", "awaiting_payment")
      refute Order.weird_transition?("awaiting_payment", "ready")
      refute Order.weird_transition?("pending", "cancelled")
      assert Order.weird_transition?("ready", "cancelled")
      assert Order.weird_transition?("ready", "confirmed")
      assert Order.weird_transition?("delivered", "ready")
    end

    test "an accidental double-tap doesn't create a second order", %{store: store} do
      token = "dup-#{System.unique_integer([:positive])}"
      items = [cart_item("Pan", 1500, 2)]

      {:ok, o1} = Orders.create_from_cart(store, token, items)
      {:ok, o2} = Orders.create_from_cart(store, token, items)

      assert o1.id == o2.id
      assert Orders.count_for_store(store) == 1
    end

    test "a DIFFERENT cart with the same subtotal is a real second order", %{store: store} do
      token = "same-total-#{System.unique_integer([:positive])}"

      {:ok, o1} = Orders.create_from_cart(store, token, [cart_item("Pan", 3000, 1)])
      {:ok, o2} = Orders.create_from_cart(store, token, [cart_item("Queque", 1500, 2)])

      assert o1.id != o2.id
      assert Orders.count_for_store(store) == 2
    end
  end

  describe "monthly contact cap (leads)" do
    alias MyoningApi.Plans
    alias MyoningApi.Storefront.Store

    test "each recorded order counts one lead and stamps the period", %{store: store} do
      {:ok, _} = Orders.create_from_cart(store, "lead-1", [cart_item("Pan", 1000, 1)])

      fresh = Repo.get!(Store, store.id)
      assert fresh.leads_used == 1
      assert fresh.leads_period == Plans.current_period()
      assert Plans.leads_used_now(fresh) == 1
    end

    test "a count from a previous month restarts instead of accumulating", %{store: store} do
      Repo.update!(Ecto.Changeset.change(store, leads_used: 999, leads_period: "2020-01"))

      # Stale period reads as zero…
      assert Plans.leads_used_now(Repo.get!(Store, store.id)) == 0

      # …and the next order restarts the counter at 1 under the new period.
      {:ok, _} = Orders.create_from_cart(store, "lead-2", [cart_item("Pan", 1000, 1)])
      fresh = Repo.get!(Store, store.id)
      assert fresh.leads_used == 1
      assert fresh.leads_period == Plans.current_period()
    end

    test "an exhausted store rejects new orders (direct-URL backstop)", %{store: store} do
      Repo.update!(
        Ecto.Changeset.change(store,
          leads_used: store.leads_cap,
          leads_period: Plans.current_period()
        )
      )

      assert {:error, :exhausted} =
               Orders.create_from_cart(store, "lead-3", [cart_item("Pan", 1000, 1)])

      assert Orders.count_for_store(store) == 0
    end
  end

  describe "buyer order flow" do
    test "tapping order records it and lists in Mis pedidos", %{conn: conn, store: store} do
      token = "buyer-#{System.unique_integer([:positive])}"
      Cart.add(token, store.slug, cart_item("Pan amasado", 1500, 2))
      conn = Plug.Test.init_test_session(conn, %{"cart_token" => token})

      {:ok, view, _} = live(conn, ~p"/#{store.slug}/cart")
      render_hook(view, "order", %{})
      assert_redirect(view, ~p"/orders")

      assert [order] = Orders.list_for_store(store)
      assert order.subtotal == 3000

      {:ok, _v, html} = live(conn, ~p"/orders")
      assert html =~ "Pendiente"
      assert html =~ "Pan amasado"
      assert html =~ store.name
    end

    test "lists orders across stores for the same device", %{conn: conn, store: store} do
      token = "multi-#{System.unique_integer([:positive])}"
      other = Factory.insert_store(%{name: "Otra Tienda", slug: "ot-#{Factory.uniq()}"})
      {:ok, _} = Orders.create_from_cart(store, token, [cart_item("Pan", 1000, 1)])
      {:ok, _} = Orders.create_from_cart(other, token, [cart_item("Vela", 2000, 1)])

      conn = Plug.Test.init_test_session(conn, %{"cart_token" => token})
      {:ok, _v, html} = live(conn, ~p"/orders")
      assert html =~ store.name
      assert html =~ "Otra Tienda"
      assert html =~ "Pan"
      assert html =~ "Vela"
    end

    test "Mis pedidos updates live when the owner changes the status", %{conn: conn, store: store} do
      token = "live-#{System.unique_integer([:positive])}"
      {:ok, order} = Orders.create_from_cart(store, token, [cart_item("Pan", 1000, 1)])
      conn = Plug.Test.init_test_session(conn, %{"cart_token" => token})

      {:ok, view, html} = live(conn, ~p"/orders")
      assert html =~ "Pendiente"

      # Owner advances the status from elsewhere -> the buyer's page reacts.
      {:ok, _} = Orders.update_status(store, order.id, "ready")
      assert render(view) =~ "Listo para retirar"
    end

    test "Mis pedidos shows an empty state for a fresh device", %{conn: conn} do
      conn = Plug.Test.init_test_session(conn, %{"cart_token" => "fresh-#{System.unique_integer([:positive])}"})
      {:ok, _v, html} = live(conn, ~p"/orders")
      assert html =~ "Aún no has hecho pedidos"
    end
  end

  describe "admin orders" do
    setup %{conn: conn} do
      owner = Factory.insert_owner()
      store = Factory.insert_store(%{slug: "a-#{Factory.uniq()}", owner_id: owner.id})

      {:ok, order} =
        Orders.create_from_cart(store, "buyertok", [cart_item("Empanada", 2000, 3)], note: "para las 18h")

      {conn, _owner} = log_in_owner_session(conn, owner)
      %{conn: conn, store: store, order: order}
    end

    test "lists orders and changes status", %{conn: conn, store: store, order: order} do
      {:ok, view, html} = live(conn, ~p"/admin/#{store.slug}/orders")
      assert html =~ "Empanada"
      assert html =~ "para las 18h"
      assert html =~ "Pendiente"

      view
      |> element("button[phx-value-id='#{order.id}'][phx-value-status='ready']")
      |> render_click()

      assert Repo.get(Order, order.id).status == "ready"
    end

    test "unusual status changes ask for confirmation", %{conn: conn, store: store, order: order} do
      {:ok, _} = Orders.update_status(store, order.id, "ready")

      {:ok, _view, html} = live(conn, ~p"/admin/#{store.slug}/orders")
      # From "ready", going back or cancelling is unusual -> confirm prompt.
      assert html =~ "Cambio inusual"
    end
  end

  # A minimal Cart item map (matches MyoningApi.Cart's shape).
  defp cart_item(name, price, qty) do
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
end
