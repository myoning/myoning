defmodule MyoningApiWeb.Admin.AdminCoverageTest do
  @moduledoc """
  Owner/admin coverage filling the gaps left by admin_live_test.exs,
  plans_test.exs, slug_test.exs and orders_test.exs.

  Everything here is driven through the real LiveView UI (render_click /
  render_submit / form / element), not bare context calls — the goal is to
  exercise the screens an owner actually touches: onboarding, dashboard,
  products, settings, orders, metrics, plus the per-store authorization gate.
  """
  use MyoningApiWeb.ConnCase

  import Ecto.Query, only: [from: 2]

  alias MyoningApi.{Factory, Orders, Owner, Plans, Repo, Storefront}
  alias MyoningApi.Storefront.{Order, Product, Store}

  # ------------------------------------------------------------------ Onboarding

  describe "onboarding form (live availability + customize)" do
    setup %{conn: conn} do
      {conn, owner} = log_in_owner_session(conn)
      %{conn: conn, owner: owner}
    end

    test "validate updates the slug preview and shows 'Disponible ✓'", %{conn: conn} do
      {:ok, view, _} = live(conn, ~p"/admin/new")

      html =
        view
        |> form("form", store: %{name: "Las Tortas de Vero"})
        |> render_change()

      # Slug is derived from the name and offered as the public link.
      assert html =~ "las-tortas-de-vero"
      assert html =~ "Disponible ✓"
      refute html =~ "Ese link ya está en uso"
    end

    test "validate flags a slug already taken by another store", %{conn: conn} do
      Factory.insert_store(%{slug: "panaderia-lis", name: "Lis"})
      {:ok, view, _} = live(conn, ~p"/admin/new")

      html =
        view
        |> form("form", store: %{name: "Panadería Lis"})
        |> render_change()

      assert html =~ "panaderia-lis"
      assert html =~ "Ese link ya está en uso, prueba otro."
      refute html =~ "Disponible ✓"
    end

    test "customize toggle reveals the slug field and lets you type your own", %{conn: conn} do
      {:ok, view, html} = live(conn, ~p"/admin/new")
      # Hidden until you opt in to a manual slug.
      refute html =~ ~s(name="store[slug]")

      html = view |> element("button", "Personalizar") |> render_click()
      assert html =~ ~s(name="store[slug]")
      # Button flips to the "back to automatic" affordance.
      assert html =~ "Usar automático"

      # Typing a custom slug drives the preview + availability independently
      # of the name.
      html =
        view
        |> form("form", store: %{name: "Cualquier Nombre", slug: "mi-slug-propio"})
        |> render_change()

      assert html =~ "mi-slug-propio"
      assert html =~ "Disponible ✓"
    end

    test "submitting a reserved slug keeps you on the form with an error", %{conn: conn, owner: owner} do
      {:ok, view, _} = live(conn, ~p"/admin/new")

      view |> element("button", "Personalizar") |> render_click()

      html =
        view
        |> form("form", store: %{name: "Admin Cosa", slug: "admin", whatsapp_phone: "+56999991111"})
        |> render_submit()

      assert html =~ "Revisa los campos marcados."
      assert Owner.list_stores(owner) == []
    end

    test "happy path creates the store and redirects to its products", %{conn: conn, owner: owner} do
      {:ok, view, _} = live(conn, ~p"/admin/new")

      view
      |> form("form", store: %{name: "Sushi Marina", category: "Sushi", city: "Maipú"})
      |> render_submit()

      assert_redirect(view, ~p"/admin/sushi-marina/products")
      assert [store] = Owner.list_stores(owner)
      assert store.slug == "sushi-marina"
      # whatsapp_phone defaults to the owner's login phone.
      assert store.whatsapp_phone == owner.phone_e164
    end
  end

  # ------------------------------------------------------------------- Dashboard

  describe "dashboard" do
    test "empty state shows the create-store CTA", %{conn: conn} do
      {conn, _owner} = log_in_owner_session(conn)
      {:ok, _view, html} = live(conn, ~p"/admin")

      assert html =~ "Aún no tienes una tienda"
      assert html =~ "Crear mi tienda"
      assert html =~ ~s(href="/admin/new")
    end

    test "lists only the current owner's stores", %{conn: conn} do
      owner = Factory.insert_owner()
      mine = Factory.insert_store(%{name: "Mía Tienda", slug: "mia-#{Factory.uniq()}", owner_id: owner.id})

      other = Factory.insert_owner()
      theirs = Factory.insert_store(%{name: "Ajena Tienda", slug: "ajena-#{Factory.uniq()}", owner_id: other.id})

      {conn, _owner} = log_in_owner_session(conn, owner)
      {:ok, _view, html} = live(conn, ~p"/admin")

      assert html =~ "Mía Tienda"
      assert html =~ "myoning.com/#{mine.slug}"
      refute html =~ "Ajena Tienda"
      refute html =~ theirs.slug
    end

    test "falls back to initials when the store has no photo nor product cover", %{conn: conn} do
      owner = Factory.insert_owner()
      Factory.insert_store(%{name: "Brisa Marina", slug: "brisa-#{Factory.uniq()}", owner_id: owner.id, image_url: nil})

      {conn, _owner} = log_in_owner_session(conn, owner)
      {:ok, _view, html} = live(conn, ~p"/admin")

      # No avatar image element, the "BM" initials chip instead (the chip text
      # is rendered with surrounding whitespace).
      assert html =~ ~r/>\s*BM\s*</
      assert html =~ "text-caramel-dark"
      refute html =~ "background-image: url("
    end

    test "uses the store photo as the avatar when present", %{conn: conn} do
      owner = Factory.insert_owner()

      Factory.insert_store(%{
        name: "Con Foto",
        slug: "foto-#{Factory.uniq()}",
        owner_id: owner.id,
        image_url: "/uploads/logo.webp"
      })

      {conn, _owner} = log_in_owner_session(conn, owner)
      {:ok, _view, html} = live(conn, ~p"/admin")

      # The single quotes around the url() are HTML-escaped in the style attr.
      assert html =~ "background-image: url(&#39;/uploads/logo.webp&#39;)"
    end
  end

  # -------------------------------------------------------------------- Products

  describe "products UI" do
    setup %{conn: conn} do
      owner = Factory.insert_owner()
      store = Factory.insert_store(%{name: "Tienda P", slug: "p-#{Factory.uniq()}", owner_id: owner.id})
      {conn, _owner} = log_in_owner_session(conn, owner)
      %{conn: conn, owner: owner, store: store}
    end

    test "the editor exposes every status option", %{conn: conn, store: store} do
      {:ok, view, _} = live(conn, ~p"/admin/#{store.slug}/products")
      html = view |> element("button", "Nuevo producto") |> render_click()

      # The select carries the English status keys with localized labels.
      for {label, value} <- [
            {"Disponible", "available"},
            {"Quedan pocas", "lowstock"},
            {"Agotado", "soldout"},
            {"Por encargo", "oncommission"},
            {"Oculto", "hidden"}
          ] do
        assert html =~ ~s(value="#{value}"), "missing status value #{value}"
        assert html =~ label, "missing status label #{label}"
      end
    end

    test "creating a product with a status persists that status", %{conn: conn, store: store} do
      {:ok, view, _} = live(conn, ~p"/admin/#{store.slug}/products")
      view |> element("button", "Nuevo producto") |> render_click()

      html =
        view
        |> form("form", product: %{name: "Queque marmolado", price: "3500", stock: "8", status: "lowstock"})
        |> render_submit()

      assert html =~ "Queque marmolado"
      product = Repo.get_by(Product, store_id: store.id, name: "Queque marmolado")
      assert product.status == "lowstock"
      assert product.price == 3500
    end

    test "the create flash confirms the product was created", %{conn: conn, store: store} do
      {:ok, view, _} = live(conn, ~p"/admin/#{store.slug}/products")
      view |> element("button", "Nuevo producto") |> render_click()

      html =
        view
        |> form("form", product: %{name: "Alfajor", price: "1200"})
        |> render_submit()

      assert html =~ "Producto creado."
    end

    test "editing an existing product changes its status and price through the form",
         %{conn: conn, store: store} do
      product = Factory.insert_product(store, %{name: "Pan viejo", price: 1000, status: "available"})
      {:ok, view, _} = live(conn, ~p"/admin/#{store.slug}/products")

      view
      |> element("button[phx-click='edit'][phx-value-id='#{product.id}']")
      |> render_click()

      view
      |> form("form", product: %{name: "Pan nuevo", price: "1800", status: "soldout"})
      |> render_submit()

      fresh = Repo.get(Product, product.id)
      assert fresh.name == "Pan nuevo"
      assert fresh.price == 1800
      assert fresh.status == "soldout"
    end

    test "the delete button carries a localized data-confirm naming the product",
         %{conn: conn, store: store} do
      product = Factory.insert_product(store, %{name: "Torta especial", price: 9000})
      {:ok, view, html} = live(conn, ~p"/admin/#{store.slug}/products")

      # The destructive button is confirm-guarded with the product name inlined.
      assert html =~ ~s(data-confirm)
      assert html =~ "¿Eliminar &quot;Torta especial&quot;? No se puede deshacer."

      # The button still works through the UI.
      view
      |> element("button[phx-click='delete'][phx-value-id='#{product.id}']")
      |> render_click()

      refute Repo.get(Product, product.id)
    end

    test "a silver store at its 10-product limit is blocked on the 11th via the UI",
         %{conn: conn, store: store} do
      for _ <- 1..10, do: Factory.insert_product(store, %{price: 1000})

      {:ok, view, _} = live(conn, ~p"/admin/#{store.slug}/products")
      # With products present the empty-state button is gone; the header "+ Nuevo"
      # action is the only "Nuevo" button.
      view |> element("button[phx-click='new']") |> render_click()

      html =
        view
        |> form("form", product: %{name: "El número once", price: "1000"})
        |> render_submit()

      # Flash explains the plan limit and points to Métricas; no 11th row saved.
      assert html =~ "Tu plan Silver permite hasta 10 productos."
      assert html =~ "Mejóralo en Métricas"
      assert Repo.aggregate(from(p in Product, where: p.store_id == ^store.id), :count) == 10
    end

    test "gold lifts the limit so the 11th saves via the UI", %{conn: conn, store: store} do
      {:ok, gold} = Owner.set_tier(store, "gold")
      for _ <- 1..10, do: Factory.insert_product(gold, %{price: 1000})

      {:ok, view, _} = live(conn, ~p"/admin/#{gold.slug}/products")
      view |> element("button[phx-click='new']") |> render_click()

      html =
        view
        |> form("form", product: %{name: "Onceavo gold", price: "1000"})
        |> render_submit()

      assert html =~ "Producto creado."
      assert Repo.aggregate(from(p in Product, where: p.store_id == ^gold.id), :count) == 11
    end
  end

  # -------------------------------------------------------------------- Settings

  describe "settings UI" do
    setup %{conn: conn} do
      owner = Factory.insert_owner()
      store = Factory.insert_store(%{name: "Ajustes Tienda", slug: "s-#{Factory.uniq()}", owner_id: owner.id})
      {conn, _owner} = log_in_owner_session(conn, owner)
      %{conn: conn, owner: owner, store: store}
    end

    test "saving the profile shows the success flash and persists every field",
         %{conn: conn, store: store} do
      {:ok, view, _} = live(conn, ~p"/admin/#{store.slug}/settings")

      html =
        view
        |> form("form[phx-submit='save']",
          store: %{
            name: "Velas Aroma",
            description: "Velas artesanales",
            category: "Velas",
            city: "Las Condes",
            whatsapp_phone: "+56977776666"
          }
        )
        |> render_submit()

      assert html =~ "Guardamos los cambios."

      fresh = Repo.get(Store, store.id)
      assert fresh.name == "Velas Aroma"
      assert fresh.description == "Velas artesanales"
      assert fresh.category == "Velas"
      assert fresh.city == "Las Condes"
      assert fresh.whatsapp_phone == "+56977776666"
    end

    test "a blank required name keeps the form and shows the validation error",
         %{conn: conn, store: store} do
      {:ok, view, _} = live(conn, ~p"/admin/#{store.slug}/settings")

      html =
        view
        |> form("form[phx-submit='save']", store: %{name: ""})
        |> render_submit()

      assert html =~ "Revisa los campos marcados."
      assert html =~ "Es obligatorio"
      # Unchanged in the DB.
      assert Repo.get(Store, store.id).name == "Ajustes Tienda"
    end

    test "opening_days checkboxes round-trip through the form", %{conn: conn, store: store} do
      {:ok, view, _} = live(conn, ~p"/admin/#{store.slug}/settings")

      view
      |> form("form[phx-submit='save']", store: %{name: "Ajustes Tienda", opening_days: ["Lunes", "Miércoles"]})
      |> render_submit()

      fresh = Repo.get(Store, store.id)
      assert "Lunes" in fresh.opening_days
      assert "Miércoles" in fresh.opening_days
      refute "Martes" in fresh.opening_days

      # The saved boxes come back checked on the next render.
      {:ok, _view, html} = live(conn, ~p"/admin/#{store.slug}/settings")
      assert html =~ ~r/value="Lunes"[^>]*checked/
      assert html =~ ~r/value="Miércoles"[^>]*checked/
    end

    test "unchecking every day clears opening_days", %{conn: conn, store: store} do
      {:ok, store} = Owner.update_store(store, %{"opening_days" => ["Lunes", "Martes"]})
      assert store.opening_days != []

      {:ok, view, _} = live(conn, ~p"/admin/#{store.slug}/settings")

      # In a browser, unchecking every day means the param is simply absent from
      # the submit. (form/3 can't express that — it reflects the DOM's currently
      # checked boxes — so we drive the real save event with the all-unchecked
      # payload directly.) The server's clean/1 defaults the missing key to [].
      render_submit(view, "save", %{"store" => %{"name" => "Ajustes Tienda"}})

      assert Repo.get(Store, store.id).opening_days == []
    end

    test "tags round-trip as a comma-separated string", %{conn: conn, store: store} do
      {:ok, view, _} = live(conn, ~p"/admin/#{store.slug}/settings")

      view
      |> form("form[phx-submit='save']", store: %{name: "Ajustes Tienda", tags: "singluten, vegana ,  artesanal"})
      |> render_submit()

      fresh = Repo.get(Store, store.id)
      assert fresh.tags == ["singluten", "vegana", "artesanal"]

      # Re-rendered back into the single comma-joined input value.
      {:ok, _view, html} = live(conn, ~p"/admin/#{store.slug}/settings")
      assert html =~ ~s(value="singluten, vegana, artesanal")
    end

    test "removing the photo clears image_url on save", %{conn: conn, store: store} do
      {:ok, store} = Owner.update_store(store, %{"image_url" => "/uploads/old-logo.jpg"})

      {:ok, view, html} = live(conn, ~p"/admin/#{store.slug}/settings")
      assert html =~ "/uploads/old-logo.jpg"

      # Flag the photo for removal, then save with no new upload.
      view |> element("button[phx-click='remove-photo']") |> render_click()

      view
      |> form("form[phx-submit='save']", store: %{name: "Ajustes Tienda"})
      |> render_submit()

      assert Repo.get(Store, store.id).image_url in [nil, ""]
    end
  end

  describe "settings slug editor (UI-only gaps)" do
    setup %{conn: conn} do
      owner = Factory.insert_owner()
      store = Factory.insert_store(%{name: "Linkable", slug: "link-#{Factory.uniq()}", owner_id: owner.id})
      {conn, _owner} = log_in_owner_session(conn, owner)
      %{conn: conn, owner: owner, store: store}
    end

    test "a brand-new slug during the cooldown renders the cooldown error in the UI",
         %{conn: conn, store: store} do
      # First rename starts the 30-day clock.
      {:ok, moved} = Owner.change_slug(store, "primer-#{Factory.uniq()}")

      {:ok, view, _} = live(conn, ~p"/admin/#{moved.slug}/settings")
      view |> element("button", "Cambiar") |> render_click()

      html =
        view
        |> form("form[phx-submit='save-link']", %{"new_slug" => "tercero-#{Factory.uniq()}"})
        |> render_submit()

      assert html =~ "Para un link nuevo debes esperar 30 días"
      # Slug unchanged.
      assert Repo.get(Store, store.id).slug == moved.slug
    end

    test "the 'Volver a /x' button bounces back to the former slug", %{conn: conn, store: store} do
      original = store.slug
      {:ok, moved} = Owner.change_slug(store, "nuevo-link-#{Factory.uniq()}")

      {:ok, view, html} = live(conn, ~p"/admin/#{moved.slug}/settings")
      # The former-slug notice with the revert affordance is shown.
      assert html =~ "Tu link anterior"
      assert html =~ "Volver a"
      assert html =~ "/#{original}"

      view |> element("button[phx-click='revert-link']") |> render_click()

      assert_redirect(view, ~p"/admin/#{original}/settings")
      assert Repo.get(Store, store.id).slug == original
    end
  end

  # ---------------------------------------------------------------------- Orders

  describe "orders UI" do
    setup %{conn: conn} do
      owner = Factory.insert_owner()
      store = Factory.insert_store(%{slug: "o-#{Factory.uniq()}", owner_id: owner.id})

      {:ok, order} =
        Orders.create_from_cart(store, "tok-#{Factory.uniq()}", [cart_item("Empanada", 2000, 3)], note: "para las 18h")

      {conn, _owner} = log_in_owner_session(conn, owner)
      %{conn: conn, owner: owner, store: store, order: order}
    end

    test "advancing a status flashes confirmation and updates the order",
         %{conn: conn, store: store, order: order} do
      {:ok, view, _} = live(conn, ~p"/admin/#{store.slug}/orders")

      html =
        view
        |> element("button[phx-value-id='#{order.id}'][phx-value-status='confirmed']")
        |> render_click()

      assert html =~ "Pedido actualizado."
      assert Repo.get(Order, order.id).status == "confirmed"
    end

    test "a weird transition button carries a localized confirm label",
         %{conn: conn, store: store, order: order} do
      {:ok, _} = Orders.update_status(store, order.id, "delivered")

      {:ok, _view, html} = live(conn, ~p"/admin/#{store.slug}/orders")

      # From "delivered", any move is unusual; the button asks first, naming the
      # target status in Spanish.
      assert html =~ "Cambio inusual: ¿marcar el pedido como"
      assert html =~ "Listo para retirar"

      # A normal forward step (pending -> confirmed) carries NO confirm guard.
      fresh = Factory.insert_store(%{slug: "ff-#{Factory.uniq()}", owner_id: store.owner_id})
      {:ok, plain} = Orders.create_from_cart(fresh, "plain-tok", [cart_item("Pan", 1000, 1)])
      {conn2, _} = log_in_owner_session(build_conn(), Repo.get!(MyoningApi.Auth.Owner, store.owner_id))
      {:ok, _v2, html2} = live(conn2, ~p"/admin/#{fresh.slug}/orders")

      refute confirm_present?(html2, plain.id, "confirmed")
    end

    test "a second admin viewing the same store updates live on a status change",
         %{conn: conn, store: store, order: order, owner: owner} do
      # Two independent admin sessions on the same store's Pedidos screen.
      {:ok, view_a, html_a} = live(conn, ~p"/admin/#{store.slug}/orders")
      assert status_badge(html_a) == "Pendiente"

      {conn_b, _} = log_in_owner_session(build_conn(), owner)
      {:ok, view_b, html_b} = live(conn_b, ~p"/admin/#{store.slug}/orders")
      assert status_badge(html_b) == "Pendiente"

      # Admin A advances the order; admin B's view reacts via PubSub (it's
      # subscribed to the store topic, no reload).
      view_a
      |> element("button[phx-value-id='#{order.id}'][phx-value-status='ready']")
      |> render_click()

      # B's status *badge* (not just any button label) flips to the new state.
      assert status_badge(render(view_b)) == "Listo para retirar"
      assert Repo.get(Order, order.id).status == "ready"
    end

    test "empty state when the store has no orders", %{conn: conn, owner: owner} do
      empty = Factory.insert_store(%{slug: "empty-#{Factory.uniq()}", owner_id: owner.id})
      {:ok, _view, html} = live(conn, ~p"/admin/#{empty.slug}/orders")
      assert html =~ "Aún no hay pedidos"
    end
  end

  # --------------------------------------------------------------------- Metrics

  describe "metrics UI" do
    setup %{conn: conn} do
      owner = Factory.insert_owner()
      store = Factory.insert_store(%{slug: "m-#{Factory.uniq()}", owner_id: owner.id})
      {conn, _owner} = log_in_owner_session(conn, owner)
      %{conn: conn, owner: owner, store: store}
    end

    test "stats reflect real order and product counts", %{conn: conn, store: store} do
      # 2 orders, 3 products of which 2 visible.
      {:ok, _} = Orders.create_from_cart(store, "o1-#{Factory.uniq()}", [cart_item("A", 1000, 1)])
      {:ok, _} = Orders.create_from_cart(store, "o2-#{Factory.uniq()}", [cart_item("B", 2000, 1)])
      Factory.insert_product(store, %{visible: true})
      Factory.insert_product(store, %{visible: true})
      Factory.insert_product(store, %{visible: false})

      {:ok, _view, html} = live(conn, ~p"/admin/#{store.slug}/metrics")

      # The "Pedidos" stat renders its value (2) in the <p> right above the
      # "Pedidos" label <p> (the .stat component's value-then-label order).
      assert html =~ ~r/>2<\/p>\s*<p[^>]*>Pedidos<\/p>/
      # Visible / total products stat.
      assert html =~ "2/3"
    end

    test "'Contactos este mes' counts the current period and ignores a stale one",
         %{conn: conn, store: store} do
      # A count stamped in a past period must read as 0 in the current month.
      Repo.update!(Ecto.Changeset.change(store, leads_used: 999, leads_period: "2020-01"))

      {:ok, _view, html} = live(conn, ~p"/admin/#{store.slug}/metrics")
      assert html =~ "Contactos este mes"
      assert html =~ "0/#{store.leads_cap}"
      refute html =~ "999/"
    end

    test "'Contactos este mes' reflects leads recorded this period", %{conn: conn, store: store} do
      {:ok, _} = Orders.create_from_cart(store, "lead-#{Factory.uniq()}", [cart_item("X", 1000, 1)])

      fresh = Repo.get!(Store, store.id)
      assert fresh.leads_period == Plans.current_period()

      {:ok, _view, html} = live(conn, ~p"/admin/#{store.slug}/metrics")
      assert html =~ "1/#{store.leads_cap}"
    end

    test "upgrading the tier re-renders the badge and the feature list", %{conn: conn, store: store} do
      {:ok, view, html} = live(conn, ~p"/admin/#{store.slug}/metrics")
      # Starts silver: free-tier features and watermark bullet.
      assert html =~ "Silver"
      assert html =~ "Hasta 10 productos"
      assert html =~ "Con sello"

      html = view |> element("button[phx-value-tier='gold']") |> render_click()

      assert html =~ "Plan cambiado a Gold"
      # Gold feature bullets now render; the silver-only ones are gone.
      assert html =~ "Hasta 50 productos"
      assert html =~ "Variantes y horarios de retiro"
      refute html =~ "Hasta 10 productos"

      assert Storefront.get_store_by_slug(store.slug).tier == "gold"
    end
  end

  # ----------------------------------------------------------- AuthZ (per store)

  describe "authorization: a store you don't own" do
    setup %{conn: conn} do
      # The logged-in owner has no claim on `other_store`.
      {conn, _owner} = log_in_owner_session(conn)
      other = Factory.insert_owner()
      other_store = Factory.insert_store(%{slug: "notmine-#{Factory.uniq()}", owner_id: other.id})
      %{conn: conn, other_store: other_store}
    end

    for section <- ~w(orders products metrics settings) do
      @tag section: section
      test "the #{section} screen flashes 'Esa tienda no es tuya.' and redirects to /admin",
           %{conn: conn, other_store: other_store, section: section} do
        assert {:error, {:live_redirect, %{to: "/admin", flash: flash}}} =
                 live(conn, "/admin/#{other_store.slug}/#{section}")

        assert flash["error"] == "Esa tienda no es tuya."
      end
    end

    test "a non-existent store slug is treated as not-yours (redirects to /admin)", %{conn: conn} do
      assert {:error, {:live_redirect, %{to: "/admin", flash: flash}}} =
               live(conn, ~p"/admin/no-such-store-#{Factory.uniq()}/products")

      assert flash["error"] == "Esa tienda no es tuya."
    end
  end

  # --------------------------------------------------------------------- helpers

  # Does the rendered Pedidos HTML carry a confirm guard on the button that
  # moves `order_id` to `status`? (Order of the two phx-value-* attrs in the
  # markup is id-then-status.)
  defp confirm_present?(html, order_id, status) do
    Regex.match?(
      ~r/phx-value-id="#{order_id}"\s+phx-value-status="#{status}"[^>]*data-confirm/,
      html
    )
  end

  # The order's status *badge* (the colored pill above the items), as opposed to
  # the status-change buttons that share status labels. It's the span carrying
  # the `text-xs font-bold` badge classes.
  defp status_badge(html) do
    [_, label] = Regex.run(~r/<span class="rounded-full px-2\.5 py-0\.5 text-xs font-bold[^"]*">\s*([^<]+?)\s*<\/span>/, html)
    label
  end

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
