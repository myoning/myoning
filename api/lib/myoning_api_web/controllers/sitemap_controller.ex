defmodule MyoningApiWeb.SitemapController do
  @moduledoc """
  GET /sitemap.xml — the public pages a crawler should index: the directory
  plus every active store page (a store's /:slug IS its shareable home).
  Generated on the fly; the catalog is small and the route is no-store, so
  search engines always read a fresh list.
  """
  use MyoningApiWeb, :controller

  alias MyoningApi.Storefront

  def index(conn, _params) do
    base = MyoningApiWeb.Endpoint.url()

    entries =
      [url_entry(base <> "/", nil), url_entry(base <> "/stores", nil)] ++
        Enum.map(Storefront.list_stores(), fn store ->
          url_entry(base <> "/" <> store.slug, store.updated_at)
        end)

    xml = """
    <?xml version="1.0" encoding="UTF-8"?>
    <urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
    #{Enum.join(entries, "\n")}
    </urlset>
    """

    conn
    |> put_resp_content_type("application/xml")
    |> send_resp(200, xml)
  end

  defp url_entry(loc, nil), do: "<url><loc>#{loc}</loc></url>"

  defp url_entry(loc, %DateTime{} = lastmod),
    do: "<url><loc>#{loc}</loc><lastmod>#{DateTime.to_date(lastmod)}</lastmod></url>"
end
