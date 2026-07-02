defmodule MyoningApiWeb.Admin.AdminLiveTest do
  @moduledoc """
  End-to-end tests for the owner admin: session auth + SOLO-STG dev login +
  product CRUD + store settings, driven through real LiveView/controller flows.
  """
  use MyoningApiWeb.ConnCase

  alias MyoningApi.Factory
  alias MyoningApi.Repo
  alias MyoningApi.Storefront.{Product, Store}

  describe "auth gate" do
    test "the panel redirects to login without a session", %{conn: conn} do
      assert {:error, {:redirect, %{to: "/admin/login"}}} = live(conn, ~p"/admin")
    end

    test "the login page renders the phone form", %{conn: conn} do
      html = conn |> get(~p"/admin/login") |> html_response(200)
      assert html =~ "Tu número de WhatsApp"
    end
  end

  describe "SOLO-STG dev login" do
    setup do
      store = Factory.insert_store(%{name: "Empanadas Tía Eli", slug: "eli-#{Factory.uniq()}"})
      %{store: store}
    end

    test "lists demo stores when enabled", %{conn: conn, store: store} do
      html = conn |> get(~p"/admin/login") |> html_response(200)
      assert html =~ "SOLO STG"
      assert html =~ store.name
    end

    test "enters as a demo store and adopts its ownership", %{conn: conn, store: store} do
      conn = csrf_post(conn, ~p"/admin/dev-login", %{"store_slug" => store.slug})

      assert redirected_to(conn) == ~p"/admin/#{store.slug}/products"
      assert get_session(conn, "owner_id")
      assert Repo.get(Store, store.id).owner_id
    end

    test "404s when disabled (production guard)", %{conn: conn, store: store} do
      Application.put_env(:myoning_api, :allow_dev_login, false)
      on_exit(fn -> Application.put_env(:myoning_api, :allow_dev_login, true) end)

      conn = csrf_post(conn, ~p"/admin/dev-login", %{"store_slug" => store.slug})
      assert response(conn, 404)
      refute get_session(conn, "owner_id")
    end
  end

  describe "OTP login" do
    test "request + verify establishes a session", %{conn: conn} do
      phone = "+56955551234"
      Process.put(:whatsapp_stub, fn _phone, code ->
        Process.put(:otp_code, code)
        :ok
      end)

      conn = get(conn, ~p"/admin/login")
      csrf = Plug.CSRFProtection.get_csrf_token()

      conn = post(conn, ~p"/admin/login", %{"_csrf_token" => csrf, "phone" => phone})
      assert html_response(conn, 200) =~ "Revisa tu WhatsApp"

      code = Process.get(:otp_code)
      assert code

      conn = post(conn, ~p"/admin/session", %{"_csrf_token" => csrf, "phone" => phone, "code" => code})
      assert redirected_to(conn) == ~p"/admin"
      assert get_session(conn, "owner_id")
    end
  end

  describe "products" do
    setup %{conn: conn} do
      owner = Factory.insert_owner()
      store = Factory.insert_store(%{name: "Tienda X", slug: "x-#{Factory.uniq()}", owner_id: owner.id})
      {conn, _owner} = log_in_owner_session(conn, owner)
      %{conn: conn, owner: owner, store: store}
    end

    test "the admin shell links back to the store list", %{conn: conn, store: store} do
      {:ok, _view, html} = live(conn, ~p"/admin/#{store.slug}/products")

      assert html =~ ~s(href="/admin")
      assert html =~ "Mis tiendas"
    end

    test "create, edit, toggle visibility, delete", %{conn: conn, store: store} do
      {:ok, view, html} = live(conn, ~p"/admin/#{store.slug}/products")
      assert html =~ "Sin productos"

      # create
      view |> element("button", "Nuevo producto") |> render_click()

      html =
        view
        |> form("form", product: %{name: "Pan amasado", price: "2000", stock: "12", status: "available", visible: "true"})
        |> render_submit()

      assert html =~ "Pan amasado"
      assert html =~ "$2.000"

      product = Repo.get_by(Product, store_id: store.id, name: "Pan amasado")
      assert product

      # toggle visibility off
      view
      |> element("button[phx-click='toggle-visible'][phx-value-id='#{product.id}']")
      |> render_click()

      refute Repo.get(Product, product.id).visible

      # edit
      view |> element("button[phx-click='edit'][phx-value-id='#{product.id}']") |> render_click()

      view
      |> form("form", product: %{name: "Pan integral", price: "2500"})
      |> render_submit()

      assert Repo.get(Product, product.id).name == "Pan integral"

      # delete
      view |> element("button[phx-click='delete'][phx-value-id='#{product.id}']") |> render_click()
      refute Repo.get(Product, product.id)
    end

    test "rejects invalid input (blank name) and keeps the editor open", %{conn: conn, store: store} do
      {:ok, view, _} = live(conn, ~p"/admin/#{store.slug}/products")
      view |> element("button", "Nuevo producto") |> render_click()

      html =
        view
        |> form("form", product: %{name: "", price: "1000"})
        |> render_submit()

      assert html =~ "Es obligatorio"
      assert Repo.aggregate(Product, :count) == 0
    end

    test "cannot manage another owner's store", %{conn: conn} do
      other = Factory.insert_owner()
      other_store = Factory.insert_store(%{slug: "other-#{Factory.uniq()}", owner_id: other.id})

      assert {:error, {:live_redirect, %{to: "/admin"}}} =
               live(conn, ~p"/admin/#{other_store.slug}/products")
    end
  end

  describe "settings" do
    setup %{conn: conn} do
      owner = Factory.insert_owner()
      store = Factory.insert_store(%{name: "Vieja", slug: "s-#{Factory.uniq()}", owner_id: owner.id})
      {conn, _owner} = log_in_owner_session(conn, owner)
      %{conn: conn, store: store}
    end

    test "updates the store profile", %{conn: conn, store: store} do
      {:ok, view, _} = live(conn, ~p"/admin/#{store.slug}/settings")

      view
      |> form("form", store: %{name: "Tienda Nueva", category: "Velas", tags: "singluten, vegana"})
      |> render_submit()

      updated = Repo.get(Store, store.id)
      assert updated.name == "Tienda Nueva"
      assert updated.category == "Velas"
      assert "singluten" in updated.tags
      assert "vegana" in updated.tags
    end

    test "the store photo (image_url) is owner-editable", %{store: store} do
      {:ok, updated} = MyoningApi.Owner.update_store(store, %{"image_url" => "/uploads/logo.jpg"})
      assert updated.image_url == "/uploads/logo.jpg"
    end
  end

  describe "onboarding" do
    test "creates a store and lands on its products", %{conn: conn} do
      {conn, owner} = log_in_owner_session(conn)
      {:ok, view, _} = live(conn, ~p"/admin/new")

      view
      |> form("form", store: %{name: "Mi Tienda Test", category: "Tortas", city: "Ñuñoa", whatsapp_phone: "+56999998888"})
      |> render_submit()

      assert_redirect(view, ~p"/admin/mi-tienda-test/products")

      assert [store] = MyoningApi.Owner.list_stores(owner)
      assert store.slug == "mi-tienda-test"
      assert store.name == "Mi Tienda Test"
    end

    test "rejects an already-taken slug", %{conn: conn} do
      Factory.insert_store(%{slug: "ocupado-test", name: "Ocupada"})
      {conn, owner} = log_in_owner_session(conn)
      {:ok, view, _} = live(conn, ~p"/admin/new")

      html =
        view
        |> form("form", store: %{name: "Ocupado Test", whatsapp_phone: "+56999990000"})
        |> render_submit()

      assert html =~ "Revisa los campos"
      assert MyoningApi.Owner.list_stores(owner) == []
    end
  end

  describe "legacy URL redirects" do
    test "old admin login URL redirects to the new English one", %{conn: conn} do
      assert redirected_to(get(conn, "/admin/entrar")) == "/admin/login"
    end

    test "old per-store admin URLs redirect to English", %{conn: conn} do
      assert redirected_to(get(conn, "/admin/vero/pedidos")) == "/admin/vero/orders"
      assert redirected_to(get(conn, "/admin/vero/ajustes")) == "/admin/vero/settings"
    end
  end

  # Establish a CSRF token in the session (the browser pipeline enforces it),
  # then POST with it — mirrors a real form submit.
  defp csrf_post(conn, path, params) do
    conn = get(conn, ~p"/admin/login")
    post(conn, path, Map.put(params, "_csrf_token", Plug.CSRFProtection.get_csrf_token()))
  end
end
