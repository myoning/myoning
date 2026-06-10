defmodule MyoningApiWeb.BuyerStorefrontTest do
  @moduledoc """
  Focused buyer-side behaviors not covered by the smoke suite: the Vitrina's
  in-page filters (search + pills + clear), storefront visibility/soldout/
  exhausted gates, and cart math edge cases (merge, separate lines, remove,
  qty floor). All driven through real LiveView actions, Spanish copy asserted.
  """
  use MyoningApiWeb.ConnCase

  alias MyoningApi.{Cart, Factory, Owner}

  defp buyer_conn(conn, token), do: Plug.Test.init_test_session(conn, %{"cart_token" => token})
  defp token, do: "buyer-#{System.unique_integer([:positive])}"

  # Today's day name AS THE DIRECTORY COMPARES IT: open_now? matches on the
  # first 3 letters of an UNACCENTED Spanish day (see DirectoryLive.es_day/1),
  # so we store the unaccented spelling to keep the pill tests deterministic on
  # any weekday. (The accent mismatch on miércoles/sábado is a real bug, with a
  # dedicated @tag :skip repro below.)
  @es_days_unaccented %{
    1 => "Lunes",
    2 => "Martes",
    3 => "Miercoles",
    4 => "Jueves",
    5 => "Viernes",
    6 => "Sabado",
    7 => "Domingo"
  }

  defp today_es, do: @es_days_unaccented[Date.day_of_week(Date.utc_today())]

  # A day name that is NOT today (so the store reads as closed now).
  defp other_day do
    Enum.find(Map.values(@es_days_unaccented), &(&1 != today_es()))
  end

  describe "Vitrina search (in-page filter)" do
    setup do
      tortas = Factory.insert_store(%{name: "Tortas de la Vero", slug: "se-a-#{Factory.uniq()}", city: "Providencia"})
      sushi = Factory.insert_store(%{name: "Sushi Nami", slug: "se-b-#{Factory.uniq()}", city: "Ñuñoa"})
      %{tortas: tortas, sushi: sushi}
    end

    test "filters by name, case- and accent-insensitively on the query side", %{conn: conn, tortas: t, sushi: s} do
      {:ok, view, _} = live(conn, ~p"/")

      # Uppercase query still matches (the filter downcases both sides).
      html = view |> form("form[phx-change='search']", %{"q" => "TORTAS"}) |> render_change()
      assert html =~ t.name
      refute html =~ s.name

      # A query matching the other store flips the result set.
      html = view |> form("form[phx-change='search']", %{"q" => "sushi"}) |> render_change()
      assert html =~ s.name
      refute html =~ t.name
    end

    test "matches on the comuna too, and an unknown query shows the empty state", %{conn: conn, tortas: t, sushi: s} do
      {:ok, view, _} = live(conn, ~p"/")

      html = view |> form("form[phx-change='search']", %{"q" => "Ñuñoa"}) |> render_change()
      assert html =~ s.name
      refute html =~ t.name

      html = view |> form("form[phx-change='search']", %{"q" => "no-existe-zzz"}) |> render_change()
      assert html =~ "No encontramos tiendas con eso."
    end

    test "Limpiar restores the default browse sections", %{conn: conn, tortas: t} do
      {:ok, view, _} = live(conn, ~p"/")

      view |> form("form[phx-change='search']", %{"q" => t.name}) |> render_change()
      # While filtering, the "Limpiar" button is offered.
      assert render(view) =~ "Limpiar"

      html = view |> element("button", "Limpiar") |> render_click()
      # Back to the default browse: the section headers reappear, no Limpiar.
      assert html =~ "Lo más pedido en tu zona"
      refute html =~ "Limpiar"
    end
  end

  describe "Vitrina pills (open_now / glutenfree / vegan)" do
    test "open_now keeps stores open today and drops the rest", %{conn: conn} do
      open = Factory.insert_store(%{name: "Abre Hoy", slug: "on-a-#{Factory.uniq()}", opening_days: [today_es()]})
      closed = Factory.insert_store(%{name: "Cerrada Hoy", slug: "on-b-#{Factory.uniq()}", opening_days: [other_day()]})

      {:ok, view, _} = live(conn, ~p"/")
      html = view |> element("button", "Abiertas ahora") |> render_click()

      assert html =~ open.name
      refute html =~ closed.name
    end

    # Regression for the accent bug: open_now? used to compare raw downcased
    # day names against unaccented prefixes, so a store stored as "Miércoles"
    # or "Sábado" read as CLOSED on exactly those days. Fixed by slugify-folding
    # the owner's day names. Exercises the accent path only on Wed/Sat.
    test "open_now matches an accented day name (miércoles/sábado)", %{conn: conn} do
      accented = %{3 => "Miércoles", 6 => "Sábado"}
      dow = Date.day_of_week(Date.utc_today())

      if day = accented[dow] do
        open = Factory.insert_store(%{name: "Acentuada Hoy", slug: "acc-#{Factory.uniq()}", opening_days: [day]})
        {:ok, view, _} = live(conn, ~p"/")
        html = view |> element("button", "Abiertas ahora") |> render_click()
        assert html =~ open.name, "a store open today (#{day}) should pass the open_now pill"
      end
    end

    test "glutenfree and vegan match on the store's tags", %{conn: conn} do
      gf = Factory.insert_store(%{name: "Sin Gluten Co", slug: "gf-#{Factory.uniq()}", tags: ["sin gluten"]})
      vg = Factory.insert_store(%{name: "Vegana Co", slug: "vg-#{Factory.uniq()}", tags: ["vegano"]})
      plain = Factory.insert_store(%{name: "Normal Co", slug: "pl-#{Factory.uniq()}", tags: []})

      {:ok, view, _} = live(conn, ~p"/")

      gf_html = view |> element("button", "Sin gluten") |> render_click()
      assert gf_html =~ gf.name
      refute gf_html =~ plain.name
      refute gf_html =~ vg.name

      # Toggling the active pill off, then choosing Vegana.
      view |> element("button", "Sin gluten") |> render_click()
      vg_html = view |> element("button", "Vegana") |> render_click()
      assert vg_html =~ vg.name
      refute vg_html =~ gf.name
      refute vg_html =~ plain.name
    end

    test "the filtered header counts the matches", %{conn: conn} do
      for i <- 1..2,
          do: Factory.insert_store(%{name: "Vegana #{i}", slug: "vc-#{Factory.uniq()}", tags: ["vegano"]})

      Factory.insert_store(%{name: "No Vegana", slug: "nv-#{Factory.uniq()}", tags: []})

      {:ok, view, _} = live(conn, ~p"/")
      html = view |> element("button", "Vegana") |> render_click()
      assert html =~ "2 tiendas"
    end
  end

  describe "storefront visibility (buyer vs admin)" do
    test "a hidden product is invisible to the buyer but still counted in admin", %{conn: conn} do
      owner = Factory.insert_owner()
      store = Factory.insert_store(%{slug: "vis-#{Factory.uniq()}", owner_id: owner.id})

      {:ok, _shown} = Owner.create_product(store, %{"name" => "Visible Cake", "price" => 5_000})
      {:ok, _hidden} = Owner.create_product(store, %{"name" => "Secret Cake", "price" => 9_000, "visible" => false})

      # Buyer storefront: only the visible one.
      {:ok, _v, buyer_html} = live(conn, ~p"/#{store.slug}")
      assert buyer_html =~ "Visible Cake"
      refute buyer_html =~ "Secret Cake"

      # Owner products admin: BOTH listed (Owner.list_products ignores visibility).
      {owner_conn, _} = log_in_owner_session(conn, owner)
      {:ok, _av, admin_html} = live(owner_conn, ~p"/admin/#{store.slug}/products")
      assert admin_html =~ "Visible Cake"
      assert admin_html =~ "Secret Cake"
      # The hidden one is flagged "Oculto" in the admin toggle.
      assert admin_html =~ "Oculto"
    end

    test "a soldout product is rendered but not a link (uncliccable card)", %{conn: conn} do
      store = Factory.insert_store(%{slug: "so-#{Factory.uniq()}"})
      shown = Factory.insert_product(store, %{name: "Pan Vivo", price: 1_000, status: "available", position: 0})
      soldout = Factory.insert_product(store, %{name: "Pan Agotado", price: 1_000, status: "soldout", position: 1})

      {:ok, _v, html} = live(conn, ~p"/#{store.slug}")

      # Both cards render; the soldout badge shows.
      assert html =~ "Pan Agotado"
      assert html =~ "Agotado"
      # The available product card is a real link…
      assert html =~ ~s|href="/#{store.slug}/p/#{shown.id}"|
      # …the soldout one is NOT (it's a dimmed, non-navigating div).
      refute html =~ ~s|href="/#{store.slug}/p/#{soldout.id}"|
    end
  end

  describe "exhausted store gates everything (buyer-side)" do
    setup %{conn: conn} do
      store =
        Factory.insert_store(%{
          slug: "ex-#{Factory.uniq()}",
          whatsapp_phone: "+56911112222",
          leads_used: 1_000,
          leads_cap: 1_000,
          leads_period: MyoningApi.Plans.current_period()
        })

      product = Factory.insert_product(store, %{name: "Torta Llena", price: 10_000, stock: 5})
      %{conn: conn, store: store, product: product}
    end

    test "storefront shows the 'completa' banner and blocks the product card", %{conn: conn, store: store, product: product} do
      {:ok, _v, html} = live(conn, ~p"/#{store.slug}")
      assert html =~ "Esta tienda está completa este mes."
      # Even though the product is available, its card is not a link when exhausted.
      refute html =~ ~s|href="/#{store.slug}/p/#{product.id}"|
    end

    test "direct product URL shows the blocked message, no add button", %{conn: conn, store: store, product: product} do
      {:ok, _v, html} = live(conn, ~p"/#{store.slug}/p/#{product.id}")
      assert html =~ "Esta tienda está completa este mes."
      refute html =~ "Agregar al carrito"
    end

    test "the cart gate replaces the order CTA even with items in the cart", %{conn: conn, store: store, product: product} do
      tok = token()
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

      {:ok, _v, html} = live(buyer_conn(conn, tok), ~p"/#{store.slug}/cart")
      # Item is present, but the order CTA is replaced by the gate.
      assert html =~ "Torta Llena"
      assert html =~ "Esta tienda está completa este mes."
      refute html =~ "Pedir por WhatsApp"
    end

    test "create_from_cart is the server-side backstop (direct call rejected)", %{store: store} do
      assert {:error, :exhausted} =
               MyoningApi.Orders.create_from_cart(store, "x", [
                 %{
                   key: "k",
                   product_id: Ecto.UUID.generate(),
                   name: "X",
                   price: 1_000,
                   qty: 1,
                   variant_id: nil,
                   variant_name: nil,
                   price_delta: 0,
                   slot_label: nil
                 }
               ])
    end
  end

  describe "cart math + line management" do
    setup %{conn: conn} do
      store = Factory.insert_store(%{slug: "cm-#{Factory.uniq()}", whatsapp_phone: "+56911112222"})

      product =
        Factory.insert_product(store, %{name: "Torta", price: 10_000, stock: 20, status: "available"})

      v_small = Factory.insert_variant(product, %{name: "Chica", price_delta: 0, is_default: true, position: 0})
      v_big = Factory.insert_variant(product, %{name: "Grande", price_delta: 4_000, position: 1})

      %{conn: conn, store: store, product: product, v_small: v_small, v_big: v_big}
    end

    test "adding the same product+variant+slot twice merges into one line", ctx do
      %{conn: conn, store: store, product: product} = ctx
      tok = token()
      bconn = buyer_conn(conn, tok)

      for _ <- 1..2 do
        {:ok, view, _} = live(bconn, ~p"/#{store.slug}/p/#{product.id}")
        view |> element("button", "Agregar al carrito") |> render_click()
      end

      # One line, qty 2 (default variant "Chica").
      items = Cart.items(tok, store.id)
      assert length(items) == 1
      assert hd(items).qty == 2
      assert hd(items).variant_name == "Chica"

      {:ok, _cv, cart_html} = live(bconn, ~p"/#{store.slug}/cart")
      # 10.000 × 2 = 20.000.
      assert cart_html =~ "$20.000"
    end

    test "a different variant is a separate line", ctx do
      %{conn: conn, store: store, product: product, v_big: v_big} = ctx
      tok = token()
      bconn = buyer_conn(conn, tok)

      # Add default (Chica).
      {:ok, v1, _} = live(bconn, ~p"/#{store.slug}/p/#{product.id}")
      v1 |> element("button", "Agregar al carrito") |> render_click()

      # Add Grande (+4.000).
      {:ok, v2, _} = live(bconn, ~p"/#{store.slug}/p/#{product.id}")
      v2 |> element(~s|button[phx-click="variant"][phx-value-id="#{v_big.id}"]|) |> render_click()
      v2 |> element("button", "Agregar al carrito") |> render_click()

      items = Cart.items(tok, store.id)
      assert length(items) == 2

      {:ok, _cv, cart_html} = live(bconn, ~p"/#{store.slug}/cart")
      assert cart_html =~ "Chica"
      assert cart_html =~ "Grande"
      # Subtotal = 10.000 (Chica) + 14.000 (Grande) = 24.000.
      assert cart_html =~ "$24.000"
    end

    test "qty floor is 1: decrement is disabled at one, and the server clamps too", ctx do
      %{conn: conn, store: store, product: product} = ctx
      tok = token()
      bconn = buyer_conn(conn, tok)

      {:ok, av, _} = live(bconn, ~p"/#{store.slug}/p/#{product.id}")
      av |> element("button", "Agregar al carrito") |> render_click()

      {:ok, cart_view, _} = live(bconn, ~p"/#{store.slug}/cart")
      key = "#{product.id}|#{ctx.v_small.id}|"
      dec = ~s|button[phx-click="qty"][phx-value-key="#{key}"][phx-value-dir="dec"]|

      # At qty 1 the decrement button is rendered disabled (the UI floor)…
      assert cart_view |> element(dec) |> render() =~ "disabled"

      # …and even a forced "dec" event clamps at 1 (the server floor: max(qty-1, 1)).
      render_hook(cart_view, "qty", %{"key" => key, "dir" => "dec"})
      assert Cart.items(tok, store.id) |> hd() |> Map.fetch!(:qty) == 1
    end

    test "removing a line empties the cart and shows the friendly message", ctx do
      %{conn: conn, store: store, product: product} = ctx
      tok = token()
      bconn = buyer_conn(conn, tok)

      {:ok, av, _} = live(bconn, ~p"/#{store.slug}/p/#{product.id}")
      av |> element("button", "Agregar al carrito") |> render_click()

      {:ok, cart_view, _} = live(bconn, ~p"/#{store.slug}/cart")
      key = "#{product.id}|#{ctx.v_small.id}|"

      html =
        cart_view
        |> element(~s|button[phx-click="remove"][phx-value-key="#{key}"]|)
        |> render_click()

      assert html =~ "Tu carrito está vacío."
      assert Cart.items(tok, store.id) == []
    end
  end
end
