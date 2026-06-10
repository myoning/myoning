defmodule MyoningApiWeb.SeoTest do
  @moduledoc """
  Share previews + crawler surface: og:/description meta (what WhatsApp link
  previews read), canonical without query params, robots/sitemap/favicon, and
  real 404s.
  """
  use MyoningApiWeb.ConnCase

  alias MyoningApi.Factory

  setup do
    store =
      Factory.insert_store(%{
        name: "Tortas Meta",
        slug: "meta-#{Factory.uniq()}",
        description: "Tortas caseras por encargo."
      })

    Factory.insert_product(store, %{
      name: "Torta",
      price: 10_000,
      image_url: "/uploads/torta-meta.jpg",
      position: 0
    })

    %{store: store}
  end

  describe "share/SEO meta tags" do
    test "store page emits og:title/description/image from the store", %{conn: conn, store: store} do
      html = conn |> get("/#{store.slug}") |> html_response(200)

      assert html =~ ~s|property="og:title" content="#{store.name}"|
      assert html =~ ~s|content="Tortas caseras por encargo."|
      # Cover photo as an ABSOLUTE og:image URL.
      assert html =~ ~r|property="og:image" content="http[^"]+/uploads/torta-meta\.jpg"|
      assert html =~ ~s|name="twitter:card" content="summary_large_image"|
    end

    test "directory falls back to the brand description", %{conn: conn} do
      html = conn |> get("/") |> html_response(200)
      assert html =~ ~s|name="description"|
      assert html =~ "Vitrinas de barrio"
    end

    test "canonical drops the query string (?lang= variants collapse)", %{conn: conn, store: store} do
      html = conn |> get("/#{store.slug}?lang=en") |> html_response(200)
      assert html =~ ~r|rel="canonical" href="http[^"]+/#{store.slug}"|
      refute html =~ ~r|rel="canonical" href="[^"]*lang=|
    end

    test "the head declares the brand favicon", %{conn: conn} do
      html = conn |> get("/") |> html_response(200)
      assert html =~ "/images/favicon.svg"
    end
  end

  describe "crawler surface" do
    test "robots.txt blocks admin/api and points at the sitemap", %{conn: conn} do
      body = conn |> get("/robots.txt") |> response(200)
      assert body =~ "Disallow: /admin"
      assert body =~ "Disallow: /api"
      assert body =~ "Sitemap:"
    end

    test "sitemap.xml lists the directory and store pages", %{conn: conn, store: store} do
      conn = get(conn, "/sitemap.xml")
      assert response_content_type(conn, :xml)
      body = response(conn, 200)
      assert body =~ "<urlset"
      assert body =~ "/stores</loc>"
      assert body =~ "/#{store.slug}</loc>"
    end
  end

  describe "real 404s" do
    test "dead store slug returns 404 with the branded page", %{conn: conn} do
      assert_error_sent 404, fn -> get(conn, "/no-existe-#{Factory.uniq()}") end
    end

    test "cart of a dead slug is a 404 too, not a silent redirect", %{conn: conn} do
      assert_error_sent 404, fn -> get(conn, "/no-existe-#{Factory.uniq()}/cart") end
    end
  end
end
