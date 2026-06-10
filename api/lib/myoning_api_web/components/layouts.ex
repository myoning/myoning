defmodule MyoningApiWeb.Layouts do
  @moduledoc """
  Holds the document layouts. `root.html.heex` is the HTML skeleton applied to
  every page (set via the `:browser` pipeline's `put_root_layout`).

  Also the home of the SEO/share helpers the `<head>` uses: LiveViews may
  assign `:meta_description` and `:meta_image` in mount (available to the root
  layout during the dead render — exactly what crawlers and WhatsApp link
  previews read); everything has branded fallbacks.
  """
  use MyoningApiWeb, :html

  embed_templates "layouts/*"

  @doc "Page description: the view's `:meta_description` assign, else the brand line."
  def meta_description(assigns) do
    assigns[:meta_description] ||
      gettext("Vitrinas de barrio: descubre microemprendimientos cerca tuyo y pide por WhatsApp.")
  end

  @doc "Absolute URL for the share image, or nil (then og:image is omitted)."
  def meta_image(assigns), do: absolute_url(assigns[:meta_image])

  @doc """
  Canonical URL: scheme+host from the endpoint, path only — no query string,
  so `?lang=` variants all point search engines at one URL.
  """
  def canonical_url(%Plug.Conn{} = conn),
    do: MyoningApiWeb.Endpoint.url() <> conn.request_path

  defp absolute_url(nil), do: nil
  defp absolute_url(""), do: nil
  defp absolute_url("http" <> _ = url), do: url
  defp absolute_url(path), do: MyoningApiWeb.Endpoint.url() <> path
end
