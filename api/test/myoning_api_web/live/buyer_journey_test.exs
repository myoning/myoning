defmodule MyoningApiWeb.BuyerJourneyTest do
  @moduledoc """
  End-to-end BUYER ↔ OWNER integration, driven through real LiveView actions.

  The centerpiece is THE GRAND JOURNEY: an owner builds a store and catalog
  (through the real `Owner` write context), then a buyer — with no account,
  only a per-device cart token — discovers it on the Vitrina, configures a
  product (variant + pickup slot + quantity), checks out, and places an order.
  We then cross to the owner's admin (a second authenticated conn), advance the
  status twice, and assert the buyer's already-mounted "Mis pedidos" reflects
  every change live, without a remount. Leads are counted exactly once.

  The supporting `describe`s fill cross-actor gaps not covered elsewhere:
  carts isolated per store and per device, orders surviving a slug rename in
  both lists, and locale persisting across live navigation through a flow.

  WhatsApp/OTP are never really sent (the store phone is used verbatim; no
  override is set in test config).
  """
  use MyoningApiWeb.ConnCase

  alias MyoningApi.{Cart, Factory, Orders, Owner, Plans, Repo}
  alias MyoningApi.Storefront.Store
  alias MyoningApiWeb.Format

  # A signed per-device buyer session (the cart token the router would mint).
  defp buyer_conn(conn, token), do: Plug.Test.init_test_session(conn, %{"cart_token" => token})
  defp token, do: "buyer-#{System.unique_integer([:positive])}"

  describe "THE GRAND JOURNEY (owner builds → buyer orders → live status)" do
    test "from an owner's first product to a buyer's live order status", %{conn: conn} do
      # ── 1. Owner builds the store + catalog through the real write context ──
      owner = Factory.insert_owner()

      {:ok, store} =
        Owner.create_store(owner, %{
          "name" => "Tortas de la Vero",
          "slug" => "vero-#{Factory.uniq()}",
          "city" => "Providencia",
          "building" => "Edificio Los Cuentos",
          "description" => "Tortas caseras por encargo"
        })

      # whatsapp_phone is auto-derived from the owner's phone (the point of phone auth).
      assert store.whatsapp_phone == owner.phone_e164

      # A plain product (no options) and the hero product with variants + slots.
      {:ok, _simple} = Owner.create_product(store, %{"name" => "Brownie", "price" => 3_000})

      {:ok, torta} =
        Owner.create_product(store, %{
          "name" => "Tres leches",
          "price" => 18_000,
          "position" => 0,
          # Stock caps the quantity stepper (cap = max(stock, 1)); give headroom
          # so the buyer can pick qty 2–3 below.
          "stock" => 10
        })

      _small = Factory.insert_variant(torta, %{name: "12 personas", price_delta: 0, is_default: true, position: 0})
      big = Factory.insert_variant(torta, %{name: "20 personas", price_delta: 6_000, position: 1})
      slot = Factory.insert_pickup_slot(torta, %{day_label: "Sáb 14 jun", hours: "17:00–19:00"})

      tok = token()
      bconn = buyer_conn(conn, tok)

      # ── 2. Buyer sees the store on the Vitrina and navigates in ──
      {:ok, _dir, dir_html} = live(bconn, ~p"/")
      assert dir_html =~ store.name

      {:ok, store_view, store_html} = live(bconn, ~p"/#{store.slug}")
      assert store_html =~ store.name
      assert store_html =~ "Tres leches"
      assert store_html =~ "$18.000"
      # No cart yet → no CTA.
      refute store_html =~ "Ver carrito"

      # The product card links to the detail page; follow it.
      {:ok, prod_view, _} =
        store_view
        |> element(~s|a[href="/#{store.slug}/p/#{torta.id}"]|)
        |> render_click()
        |> follow_redirect(bconn)

      # ── 3. Buyer configures: pick the +$6.000 variant, the slot, qty 2 ──
      prod_view
      |> element(~s|button[phx-click="variant"][phx-value-id="#{big.id}"]|)
      |> render_click()

      prod_view
      |> element(~s|button[phx-click="slot"][phx-value-id="#{slot.id}"]|)
      |> render_click()

      html = prod_view |> element(~s|button[phx-click="qty"][phx-value-dir="inc"]|) |> render_click()
      # unit = 18.000 + 6.000 = 24.000; total at qty 2 = 48.000.
      assert html =~ "$48.000"

      # Add to cart → flash + bounce back to the storefront.
      {:ok, store_view2, store_html2} =
        prod_view |> element("button", "Agregar al carrito") |> render_click() |> follow_redirect(bconn)

      assert store_html2 =~ "Agregado: Tres leches"

      # ── 4. Storefront shows the cart CTA with the right count + total ──
      assert store_html2 =~ "Ver carrito"
      assert store_html2 =~ "2 ítems"
      assert store_html2 =~ "$48.000"

      {:ok, cart_view, _} =
        store_view2
        |> element(~s|a[href="/#{store.slug}/cart"]|)
        |> render_click()
        |> follow_redirect(bconn)

      # ── 5. Cart math: unit incl. price_delta, line, subtotal ──
      cart_html = render(cart_view)
      assert cart_html =~ "Tres leches"
      assert cart_html =~ "20 personas"
      # Slot label is visible to the buyer in the cart.
      assert cart_html =~ "Sáb 14 jun · 17:00–19:00"
      # Line total = 24.000 × 2 = 48.000 (price_delta folded into the unit).
      assert cart_html =~ "$48.000"

      key = "#{torta.id}|#{big.id}|#{slot.id}"

      # Bump to qty 3 from the cart, then attach a note.
      cart_html =
        cart_view
        |> element(~s|button[phx-click="qty"][phx-value-key="#{key}"][phx-value-dir="inc"]|)
        |> render_click()

      assert cart_html =~ "$72.000"
      render_hook(cart_view, "note", %{"note" => "Sin nueces, por favor"})

      # ── 6. Place the order → redirect to /orders, cart cleared ──
      render_hook(cart_view, "order", %{})
      assert_redirect(cart_view, ~p"/orders")

      assert [order] = Orders.list_for_store(store)
      assert order.subtotal == 72_000
      assert order.status == "pending"
      assert order.note == "Sin nueces, por favor"
      assert Cart.items(tok, store.id) == []

      # ── 7. Buyer's "Mis pedidos" shows Pendiente + the items ──
      {:ok, buyer_orders_view, buyer_orders_html} = live(bconn, ~p"/orders")
      assert buyer_orders_html =~ "Pendiente"
      assert buyer_orders_html =~ "3× Tres leches"
      assert buyer_orders_html =~ "20 personas"
      assert buyer_orders_html =~ store.name
      assert buyer_orders_html =~ "$72.000"

      # ── 8. Owner (second, authenticated conn) sees the order with note + items ──
      {owner_conn, _} = log_in_owner_session(conn, owner)
      {:ok, _admin_view, admin_html} = live(owner_conn, ~p"/admin/#{store.slug}/orders")
      assert admin_html =~ "Tres leches"
      assert admin_html =~ "20 personas"
      assert admin_html =~ "Sin nueces, por favor"
      assert admin_html =~ "Pendiente"
      assert admin_html =~ "$72.000"

      # ── 9. Owner advances the status twice; buyer's MOUNTED view reacts live ──
      # PubSub broadcast happens in the caller (owner) process, synchronously,
      # so re-rendering the buyer view after each change observes it — no remount.
      {:ok, _} = Orders.update_status(store, order.id, "confirmed")
      assert render(buyer_orders_view) =~ "Confirmado"
      refute render(buyer_orders_view) =~ "Pendiente"

      {:ok, _} = Orders.update_status(store, order.id, "ready")
      assert render(buyer_orders_view) =~ "Listo para retirar"

      # ── 10. Exactly one lead counted against the monthly cap ──
      fresh = Repo.get!(Store, store.id)
      assert fresh.leads_used == 1
      assert fresh.leads_period == Plans.current_period()
    end
  end

  describe "cart isolation (per store AND per device)" do
    setup %{conn: conn} do
      a = Factory.insert_store(%{name: "Tienda A", slug: "iso-a-#{Factory.uniq()}"})
      b = Factory.insert_store(%{name: "Tienda B", slug: "iso-b-#{Factory.uniq()}"})
      pa = Factory.insert_product(a, %{name: "Pan A", price: 1_000})
      pb = Factory.insert_product(b, %{name: "Pan B", price: 2_000})
      %{conn: conn, a: a, b: b, pa: pa, pb: pb}
    end

    test "the same device's cart at store A doesn't bleed into store B", ctx do
      %{conn: conn, a: a, b: b, pa: pa} = ctx
      tok = token()
      bconn = buyer_conn(conn, tok)

      {:ok, view, _} = live(bconn, ~p"/#{a.slug}/p/#{pa.id}")
      view |> element("button", "Agregar al carrito") |> render_click()

      # Store A shows the CTA…
      {:ok, _va, html_a} = live(bconn, ~p"/#{a.slug}")
      assert html_a =~ "Ver carrito"
      # …store B (same device) does not.
      {:ok, _vb, html_b} = live(bconn, ~p"/#{b.slug}")
      refute html_b =~ "Ver carrito"

      assert [%{name: "Pan A"}] = Cart.items(tok, a.id)
      assert Cart.items(tok, b.id) == []
    end

    test "two devices at the same store keep separate carts", ctx do
      %{conn: conn, a: a, pa: pa} = ctx
      tok1 = token()
      tok2 = token()

      {:ok, v1, _} = live(buyer_conn(conn, tok1), ~p"/#{a.slug}/p/#{pa.id}")
      v1 |> element("button", "Agregar al carrito") |> render_click()

      # Device 2 (fresh token) sees an empty store, no CTA.
      {:ok, _v2, html2} = live(buyer_conn(conn, tok2), ~p"/#{a.slug}")
      refute html2 =~ "Ver carrito"

      assert Cart.count(Cart.items(tok1, a.id)) == 1
      assert Cart.items(tok2, a.id) == []
    end
  end

  describe "orders survive a slug rename (buyer + owner)" do
    test "both histories keep the order after the store moves to a new slug", %{conn: conn} do
      owner = Factory.insert_owner()
      store = Factory.insert_store(%{name: "Mudanza", slug: "old-#{Factory.uniq()}", owner_id: owner.id})
      tok = token()

      Cart.add(tok, store.id, cart_item("Torta", 10_000, 1))
      bconn = buyer_conn(conn, tok)

      {:ok, cart_view, _} = live(bconn, ~p"/#{store.slug}/cart")
      render_hook(cart_view, "order", %{})
      assert_redirect(cart_view, ~p"/orders")

      # Owner renames the public link AFTER the order exists.
      {:ok, renamed} = Owner.change_slug(store, "new-#{Factory.uniq()}")

      # Buyer history (keyed by device token, order tied to store id) survives.
      {:ok, _bo, buyer_html} = live(bconn, ~p"/orders")
      assert buyer_html =~ "Mudanza"
      assert buyer_html =~ "Torta"
      # And the store link in the history points at the NEW slug.
      assert buyer_html =~ ~s|href="/#{renamed.slug}"|

      # Owner admin (under the new slug) still lists it.
      {owner_conn, _} = log_in_owner_session(conn, owner)
      {:ok, _ao, admin_html} = live(owner_conn, ~p"/admin/#{renamed.slug}/orders")
      assert admin_html =~ "Torta"
      assert Orders.count_for_store(renamed) == 1
    end
  end

  describe "locale persists across live navigation (a flow in English)" do
    test "?lang=en sticks across store → cart → orders while data stays Spanish", %{conn: conn} do
      owner = Factory.insert_owner()
      # A phone is what makes the "Order via WhatsApp" CTA render (wa_link/2 is
      # nil without one) — every real store has one from phone-OTP onboarding.
      store =
        Factory.insert_store(%{
          name: "Tía Eli",
          slug: "lang-#{Factory.uniq()}",
          owner_id: owner.id,
          whatsapp_phone: "+56911112222"
        })

      tok = token()
      Cart.add(tok, store.id, cart_item("Kuchen", 9_000, 1))

      # The ?lang=en switch is negotiated on the dead request and remembered in
      # the session, so subsequent live pages stay English with no further ?lang.
      bconn = buyer_conn(conn, tok) |> Plug.Conn.put_req_header("accept-language", "es-CL,es;q=0.9")
      bconn = get(bconn, ~p"/#{store.slug}?lang=en")
      assert html_response(bconn, 200) =~ "Products"

      # Store page: English chrome, Spanish owner content.
      {:ok, _sv, store_html} = live(bconn, ~p"/#{store.slug}")
      assert store_html =~ "Products"
      assert store_html =~ "About"
      assert store_html =~ "Tía Eli"

      # Cart page (live nav within the same session): still English.
      {:ok, _cv, cart_html} = live(bconn, ~p"/#{store.slug}/cart")
      assert cart_html =~ "Your cart"
      assert cart_html =~ "Order via WhatsApp"
      # Owner-typed product name is never translated.
      assert cart_html =~ "Kuchen"

      # Orders page: still English chrome.
      {:ok, _ov, orders_html} = live(bconn, ~p"/orders")
      assert orders_html =~ "My orders"
      refute orders_html =~ "Mis pedidos"
    end
  end

  describe "Mis pedidos ordering + status labels" do
    test "interleaves stores newest-first and labels match Format", %{conn: conn} do
      tok = token()
      old = Factory.insert_store(%{name: "Vieja", slug: "ord-old-#{Factory.uniq()}"})
      new = Factory.insert_store(%{name: "Nueva", slug: "ord-new-#{Factory.uniq()}"})

      # Force placed_at order: `old` first (earlier), `new` second (later).
      {:ok, o1} = Orders.create_from_cart(old, tok, [cart_item("Item viejo", 1_000, 1)])
      backdate(o1, ~U[2026-01-01 10:00:00Z])
      {:ok, o2} = Orders.create_from_cart(new, tok, [cart_item("Item nuevo", 2_000, 1)])
      backdate(o2, ~U[2026-06-01 10:00:00Z])

      # Advance the newest to a non-default status to check the label mapping.
      {:ok, _} = Orders.update_status(new, o2.id, "ready")

      {:ok, _v, html} = live(buyer_conn(conn, tok), ~p"/orders")

      # Newest store's name appears before the older one's in the document.
      {newest_at, _} = :binary.match(html, "Nueva")
      {oldest_at, _} = :binary.match(html, "Vieja")
      assert newest_at < oldest_at

      # Status badge text comes straight from Format.order_status_label/1.
      assert html =~ Format.order_status_label("ready")
      assert html =~ Format.order_status_label("pending")
    end
  end

  # ---- helpers ---------------------------------------------------------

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

  defp backdate(order, %DateTime{} = at) do
    order
    |> Ecto.Changeset.change(placed_at: DateTime.truncate(at, :second))
    |> Repo.update!()
  end
end
