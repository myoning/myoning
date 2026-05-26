defmodule MyoningApiWeb.DirectoryLiveTest do
  @moduledoc "Vitrina category/grouping pages (/category/:slug) + reserved slugs."
  use MyoningApiWeb.ConnCase

  alias MyoningApi.Factory
  alias MyoningApi.Storefront.Store

  describe "category pages" do
    setup do
      a = Factory.insert_store(%{name: "Tortas A", slug: "ta-#{Factory.uniq()}", city: "Providencia", category: "Tortas"})
      b = Factory.insert_store(%{name: "Empanadas B", slug: "eb-#{Factory.uniq()}", city: "Providencia", category: "Empanadas"})
      c = Factory.insert_store(%{name: "Lejana C", slug: "lc-#{Factory.uniq()}", city: "Maipú", category: "Tortas"})
      %{a: a, b: b, c: c}
    end

    test "home tiles link to /category/:slug (real URLs, not in-page filters)", %{conn: conn} do
      {:ok, _v, html} = live(conn, ~p"/")
      assert html =~ ~s|href="/category/providencia"|
      assert html =~ ~s|href="/category/tortas"|
    end

    test "comuna page lists its stores and offers a back link", %{conn: conn, a: a, b: b, c: c} do
      {:ok, _v, html} = live(conn, ~p"/category/providencia")
      assert html =~ a.name
      assert html =~ b.name
      refute html =~ c.name
      assert html =~ "Volver a la vitrina"
      assert html =~ ~s|href="/"|
    end

    test "category page spans comunas", %{conn: conn, a: a, b: b, c: c} do
      {:ok, _v, html} = live(conn, ~p"/category/tortas")
      assert html =~ a.name
      assert html =~ c.name
      refute html =~ b.name
    end

    test "unknown grouping shows an empty state", %{conn: conn} do
      {:ok, _v, html} = live(conn, ~p"/category/no-existe-jamas")
      assert html =~ "Todavía no hay tiendas en esta categoría"
    end
  end

  describe "reserved slugs" do
    test "a store cannot claim a route/grouping word like \"category\"" do
      cs = Store.changeset(%Store{}, %{name: "X", slug: "category"})
      refute cs.valid?
      assert cs.errors[:slug]
    end

    test "normal slugs still pass" do
      cs = Store.changeset(%Store{}, %{name: "X", slug: "tortas-de-vero"})
      assert cs.valid?
    end
  end

  describe "store covers" do
    test "Vitrina cards use a product photo as the store cover", %{conn: conn} do
      store = Factory.insert_store(%{name: "Con Foto", slug: "cf-#{Factory.uniq()}", city: "Macul"})
      Factory.insert_product(store, %{name: "P", price: 1000, image_url: "/uploads/cover-test.jpg", position: 0})

      {:ok, _v, html} = live(conn, ~p"/")
      assert html =~ "/uploads/cover-test.jpg"
    end

    test "a store's own image wins over a product photo as cover", %{conn: conn} do
      store = Factory.insert_store(%{name: "Con Logo", slug: "logo-#{Factory.uniq()}", city: "Macul", image_url: "/uploads/store.jpg"})
      Factory.insert_product(store, %{name: "P", price: 1000, image_url: "/uploads/prod.jpg"})

      {:ok, _v, html} = live(conn, ~p"/")
      assert html =~ "/uploads/store.jpg"
    end
  end
end
