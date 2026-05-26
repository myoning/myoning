defmodule MyoningApi.Slug do
  @moduledoc "URL-safe slugs from human text: lowercase, accent-stripped, dashed."

  def slugify(nil), do: ""

  def slugify(value) do
    value
    |> to_string()
    |> String.downcase()
    |> :unicode.characters_to_nfd_binary()
    |> String.replace(~r/[\x{0300}-\x{036f}]/u, "")
    |> String.replace(~r/[^a-z0-9]+/u, "-")
    |> String.trim("-")
  end
end
