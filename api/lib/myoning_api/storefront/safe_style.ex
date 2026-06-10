defmodule MyoningApi.Storefront.SafeStyle do
  @moduledoc """
  Changeset validators for values that get interpolated into inline CSS
  (`background-image: url('…')`, gradient color stops). HEEx escapes HTML
  entities, but the browser DECODES them before the CSS parser runs, so a
  quote inside these values re-opens the declaration — classic stored CSS
  injection (an owner could paint an overlay over the public directory).
  The defense is allowlisting the shape, not escaping.
  """
  import Ecto.Changeset

  # A local upload path, or an http(s) URL containing none of the characters
  # that can break out of url('…'): quotes, parens, semicolons, backslashes,
  # whitespace. Query strings (?w=640&fit=crop) pass fine.
  @image_url ~r{^(/uploads/[A-Za-z0-9._-]+|https?://[^\s'"()\\;]+)$}

  @hex_color ~r/^#[0-9A-Fa-f]{3,8}$/

  @doc "Restrict an image-URL field to safe-for-inline-CSS shapes."
  def validate_image_url(changeset, field) do
    validate_format(changeset, field, @image_url)
  end

  @doc "Restrict a gradient (list of color stops) to hex colors."
  def validate_colors(changeset, field) do
    validate_change(changeset, field, fn ^field, colors ->
      if Enum.all?(colors, &(is_binary(&1) and Regex.match?(@hex_color, &1))),
        do: [],
        else: [{field, {"is invalid", []}}]
    end)
  end
end
