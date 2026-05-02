defmodule MyoningApi.StorefrontTest do
  use MyoningApi.DataCase, async: true

  alias MyoningApi.{Repo, Storefront}
  alias MyoningApi.Storefront.Store

  describe "slug_available?/1" do
    test "rejects malformed slugs" do
      refute Storefront.slug_available?("")
      refute Storefront.slug_available?("a")
      refute Storefront.slug_available?("Has-Capitals")
      refute Storefront.slug_available?("-leading")
      refute Storefront.slug_available?("trailing-")
      refute Storefront.slug_available?("with spaces")
    end

    test "accepts well-formed slugs that aren't taken" do
      assert Storefront.slug_available?("vero")
      assert Storefront.slug_available?("tortas-de-vero")
      assert Storefront.slug_available?("a1")
    end

    test "rejects slugs already in use" do
      {:ok, _} =
        %Store{}
        |> Store.changeset(%{slug: "taken-slug", name: "Tienda taken"})
        |> Repo.insert()

      refute Storefront.slug_available?("taken-slug")
    end
  end
end
