defmodule MyoningApiWeb.PlansTest do
  @moduledoc "Store tiers (silver/gold/diamond), feature gating, and the staging-only free upgrade."
  use MyoningApiWeb.ConnCase

  alias MyoningApi.{Factory, Owner, Plans, Storefront}

  describe "Plans" do
    test "tiers, limits and watermark" do
      assert Plans.tiers() == ~w(silver gold diamond)
      assert Plans.product_limit("silver") == 10
      assert Plans.product_limit("gold") == 50
      assert Plans.product_limit("diamond") == :infinity
      assert Plans.leads_cap("silver") == 1_000
      assert Plans.leads_cap("gold") == 10_000
      assert Plans.watermark?("silver")
      refute Plans.watermark?("gold")
    end
  end

  describe "tier gating" do
    setup do
      %{store: Factory.insert_store(%{slug: "p-#{Factory.uniq()}"})}
    end

    test "set_tier updates the tier and the contact cap", %{store: store} do
      {:ok, gold} = Owner.set_tier(store, "gold")
      assert gold.tier == "gold"
      assert gold.leads_cap == 10_000
      assert {:error, :invalid_tier} = Owner.set_tier(store, "platinum")
    end

    test "silver blocks past its product limit; gold lifts it", %{store: store} do
      for _ <- 1..10, do: Factory.insert_product(store, %{price: 1000})
      assert {:error, :plan_limit} = Owner.create_product(store, %{"name" => "Extra", "price" => 1000})

      {:ok, gold} = Owner.set_tier(store, "gold")
      assert {:ok, _} = Owner.create_product(gold, %{"name" => "Extra", "price" => 1000})
    end
  end

  describe "storefront watermark" do
    test "silver shows the badge, gold doesn't", %{conn: conn} do
      silver = Factory.insert_store(%{slug: "s-#{Factory.uniq()}"})
      {:ok, _v, html} = live(conn, ~p"/#{silver.slug}")
      assert html =~ "Hecho con"

      gold = Factory.insert_store(%{slug: "g-#{Factory.uniq()}", tier: "gold"})
      {:ok, _v, html} = live(conn, ~p"/#{gold.slug}")
      refute html =~ "Hecho con"
    end
  end

  describe "staging free upgrade (Métricas)" do
    setup %{conn: conn} do
      owner = Factory.insert_owner()
      store = Factory.insert_store(%{slug: "m-#{Factory.uniq()}", owner_id: owner.id})
      {conn, _owner} = log_in_owner_session(conn, owner)
      %{conn: conn, store: store}
    end

    test "shows the SOLO-STG upgrade and changes tier with one click", %{conn: conn, store: store} do
      {:ok, view, html} = live(conn, ~p"/admin/#{store.slug}/metrics")
      assert html =~ "Silver"
      assert html =~ "SOLO STG"

      view |> element("button[phx-value-tier='gold']") |> render_click()
      assert Storefront.get_store_by_slug(store.slug).tier == "gold"
    end

    test "upgrade is inert when disabled (production guard)", %{conn: conn, store: store} do
      Application.put_env(:myoning_api, :allow_free_upgrade, false)
      on_exit(fn -> Application.put_env(:myoning_api, :allow_free_upgrade, true) end)

      {:ok, view, html} = live(conn, ~p"/admin/#{store.slug}/metrics")
      refute html =~ "SOLO STG"

      render_hook(view, "upgrade", %{"tier" => "gold"})
      assert Storefront.get_store_by_slug(store.slug).tier == "silver"
    end
  end
end
