defmodule MyoningApiWeb.QaBossFixesTest do
  @moduledoc """
  Pins the fixes applied after the QA campaign's findings:
  (1) the chosen pickup slot is visible in BOTH order lists (it was captured
  and sent to WhatsApp but hidden exactly where fulfillment happens), and
  (2) an unmanaged stock (0) no longer locks buyers to quantity 1.
  The accent fix for open_now is pinned in buyer_storefront_test.exs.
  """
  use MyoningApiWeb.ConnCase

  alias MyoningApi.{Factory, Orders}

  test "pickup slot shows in the owner's Pedidos and the buyer's Mis pedidos", %{conn: conn} do
    owner = Factory.insert_owner()
    store = Factory.insert_store(%{slug: "slot-#{Factory.uniq()}", owner_id: owner.id})
    token = "slot-buyer-#{Factory.uniq()}"

    item = %{
      key: "k",
      product_id: Ecto.UUID.generate(),
      name: "Torta",
      price: 10_000,
      qty: 1,
      variant_id: nil,
      variant_name: nil,
      price_delta: 0,
      slot_label: "Sáb 14 jun · 17:00–19:00"
    }

    {:ok, _order} = Orders.create_from_cart(store, token, [item])

    buyer_conn = Plug.Test.init_test_session(conn, %{"cart_token" => token})
    {:ok, _v, buyer_html} = live(buyer_conn, ~p"/orders")
    assert buyer_html =~ "Sáb 14 jun · 17:00–19:00"

    {admin_conn, _} = log_in_owner_session(build_conn(), owner)
    {:ok, _v, admin_html} = live(admin_conn, ~p"/admin/#{store.slug}/orders")
    assert admin_html =~ "Sáb 14 jun · 17:00–19:00"
  end

  test "unmanaged stock (0) allows quantity beyond 1", %{conn: conn} do
    store = Factory.insert_store(%{slug: "qty-#{Factory.uniq()}"})
    product = Factory.insert_product(store, %{name: "Pan", price: 1000, stock: 0})

    conn = Plug.Test.init_test_session(conn, %{"cart_token" => "qty-#{Factory.uniq()}"})
    {:ok, view, _} = live(conn, ~p"/#{store.slug}/p/#{product.id}")

    view |> element("button[phx-value-dir='inc']") |> render_click()
    html = view |> element("button[phx-value-dir='inc']") |> render_click()
    assert html =~ ~s(<span class="w-8 text-center text-sm font-bold">3</span>)
  end

  test "managed stock still caps the stepper", %{conn: conn} do
    store = Factory.insert_store(%{slug: "cap-#{Factory.uniq()}"})
    product = Factory.insert_product(store, %{name: "Pan", price: 1000, stock: 2})

    conn = Plug.Test.init_test_session(conn, %{"cart_token" => "cap-#{Factory.uniq()}"})
    {:ok, view, _} = live(conn, ~p"/#{store.slug}/p/#{product.id}")

    view |> element("button[phx-value-dir='inc']") |> render_click()
    html = view |> element("button[phx-value-dir='inc']") |> render_click()
    # Capped at the managed stock of 2.
    assert html =~ ~s(<span class="w-8 text-center text-sm font-bold">2</span>)
  end
end
