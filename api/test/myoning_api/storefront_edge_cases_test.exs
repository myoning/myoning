defmodule MyoningApi.StorefrontEdgeCasesTest do
  @moduledoc """
  Edge-case coverage for the public storefront read path, built on
  `MyoningApi.Factory` and the shared `Scenarios` catalog. Each test pins one
  boundary so cases stop slipping. This is the executable checklist.
  """
  use MyoningApi.DataCase, async: true

  import MyoningApi.Factory

  alias MyoningApi.Storefront
  alias MyoningApi.Storefront.{Store, Product, Scenarios}

  describe "list_products_for_slug/1 — visibility + ordering" do
    test "hides invisible products and orders the rest by position" do
      store = insert_store(%{slug: "edge-vis"})
      insert_product(store, %{name: "B segundo", position: 2, visible: true})
      insert_product(store, %{name: "A primero", position: 1, visible: true})
      insert_product(store, %{name: "Oculto", position: 3, visible: false})

      names = "edge-vis" |> Storefront.list_products_for_slug() |> Enum.map(& &1.name)
      assert names == ["A primero", "B segundo"]
    end

    test "empty store returns no products" do
      insert_store(%{slug: "edge-empty"})
      assert Storefront.list_products_for_slug("edge-empty") == []
    end

    test "unknown slug returns no products (not an error)" do
      assert Storefront.list_products_for_slug("does-not-exist") == []
    end

    test "preloads variants and pickup slots ordered by position" do
      store = insert_store(%{slug: "edge-rich"})
      p = insert_product(store, %{name: "Rico", position: 1})
      insert_variant(p, %{name: "Segunda", position: 2})
      insert_variant(p, %{name: "Primera", position: 1})
      insert_pickup_slot(p, %{day_label: "B", hours: "x", position: 2})
      insert_pickup_slot(p, %{day_label: "A", hours: "x", position: 1})

      [loaded] = Storefront.list_products_for_slug("edge-rich")
      assert Enum.map(loaded.variants, & &1.name) == ["Primera", "Segunda"]
      assert Enum.map(loaded.pickup_slots, & &1.day_label) == ["A", "B"]
    end
  end

  describe "get_store_by_slug/1" do
    test "returns a paused store (paused stays visible, banner is a UI concern)" do
      insert_store(%{slug: "edge-paused", is_paused: true})
      assert %Store{is_paused: true} = Storefront.get_store_by_slug("edge-paused")
    end

    test "returns nil for unknown slug" do
      assert Storefront.get_store_by_slug("nope") == nil
    end

    test "preserves unicode and accents round-trip" do
      insert_store(%{slug: "edge-uni", name: "Ñoño ✨ áéíóú"})
      assert Storefront.get_store_by_slug("edge-uni").name == "Ñoño ✨ áéíóú"
    end
  end

  describe "list_reviews_for_slug/1" do
    test "most recent first; empty store has none" do
      store = insert_store(%{slug: "edge-rev"})
      older = DateTime.utc_now() |> DateTime.add(-10, :day) |> DateTime.truncate(:second)
      newer = DateTime.utc_now() |> DateTime.add(-1, :day) |> DateTime.truncate(:second)
      insert_review(store, %{text: "vieja", placed_at: older})
      insert_review(store, %{text: "nueva", placed_at: newer})

      assert ["nueva", "vieja"] ==
               "edge-rev" |> Storefront.list_reviews_for_slug() |> Enum.map(& &1.text)

      insert_store(%{slug: "edge-norev"})
      assert Storefront.list_reviews_for_slug("edge-norev") == []
    end
  end

  describe "Product.changeset — boundaries" do
    setup do
      %{store: insert_store()}
    end

    test "price 0 is allowed", %{store: store} do
      assert Product.changeset(%Product{}, %{store_id: store.id, name: "x", price: 0}).valid?
    end

    test "negative price is rejected", %{store: store} do
      cs = Product.changeset(%Product{}, %{store_id: store.id, name: "x", price: -1})
      refute cs.valid?
      assert errors_on(cs)[:price]
    end

    test "large price is preserved", %{store: store} do
      assert insert_product(store, %{price: 1_000_000}).price == 1_000_000
    end

    test "invalid status is rejected", %{store: store} do
      refute Product.changeset(%Product{}, %{
               store_id: store.id,
               name: "x",
               price: 1,
               status: "nonsense"
             }).valid?
    end

    test "all five valid statuses are accepted", %{store: store} do
      for st <- ~w(available lowstock soldout oncommission hidden) do
        assert Product.changeset(%Product{}, %{store_id: store.id, name: "x", price: 1, status: st}).valid?,
               "status #{st} should be valid"
      end
    end
  end

  describe "Scenarios catalog (shared with the staging seed)" do
    test "seed_all inserts every slug and is re-runnable" do
      Scenarios.seed_all()
      # second run must not crash or duplicate (idempotent)
      Scenarios.seed_all()

      for slug <- Scenarios.slugs() do
        assert Storefront.get_store_by_slug(slug), "missing scenario #{slug}"
      end

      assert length(Scenarios.slugs()) == 13
    end

    test "demo-empty has zero products; demo-invisible hides the hidden one" do
      Scenarios.seed_all()

      assert Storefront.list_products_for_slug("demo-empty") == []

      names = "demo-invisible" |> Storefront.list_products_for_slug() |> Enum.map(& &1.name)
      refute "Oculto" in names
      assert "Visible A" in names and "Visible B" in names
    end

    test "purge_all removes the whole catalog" do
      Scenarios.seed_all()
      assert Scenarios.purge_all() >= 13
      assert Storefront.get_store_by_slug("demo-typical") == nil
    end
  end
end
