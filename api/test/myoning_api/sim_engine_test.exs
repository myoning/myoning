defmodule MyoningApi.SimEngineTest do
  @moduledoc """
  Drives `MyoningApi.Sim.Engine` end-to-end against a tiny INLINE universe (no
  JSON files on disk) at a small, fast volume. Exercises the contexts the real
  simulation uses, so it doubles as a smoke test of the order/review/tier paths.

  PubSub note: under the test app the real `MyoningApi.PubSub` is already
  running, and the engine's broadcasts go through it fine — the engine never
  starts its own (that's the Mix task's job, which tolerates :already_started).
  """
  use MyoningApi.DataCase, async: false

  import Ecto.Query

  alias MyoningApi.{Plans, Repo}
  alias MyoningApi.Auth.Owner
  alias MyoningApi.Sim.Engine
  alias MyoningApi.Storefront.{Order, Product, Review, Store}

  # ── inline universe ───────────────────────────────────────────────────
  #
  # Three NEW stores covering the pains the spec asks the test to assert:
  #   * leads_exhausted   — high traffic, blocks after ~4 orders
  #   * product_limit_upgrade — starts at the 10-product silver cap, upgrades
  #   * plain gold store with variants (no pain)
  # plus 3 buyers and a small category-keyed review bank.

  defp inline_universe do
    %{
      "stores" => [
        %{
          "slug" => "sim-leads",
          "name" => "Pan del Bloque",
          "category" => "panaderia",
          "activity_weight" => 6.0,
          "reply_rate" => 1.0,
          "pain" => "leads_exhausted",
          "products" => [
            %{"name" => "Marraqueta", "price" => 1500, "stock" => 50},
            %{"name" => "Hallulla", "price" => 1400, "stock" => 50}
          ]
        },
        %{
          "slug" => "sim-upgrade",
          "name" => "Tortas Vero",
          "category" => "reposteria",
          "activity_weight" => 2.0,
          "reply_rate" => 0.5,
          "pain" => "product_limit_upgrade",
          # Exactly 10 products → the 11th attempt mid-sim must hit :plan_limit.
          "products" => for(i <- 1..10, do: %{"name" => "Torta #{i}", "price" => 10_000 + i * 500, "stock" => 5})
        },
        %{
          "slug" => "sim-gold",
          "name" => "Cafe Esquina",
          "category" => "cafeteria",
          "tier" => "gold",
          "activity_weight" => 3.0,
          "reply_rate" => 0.8,
          "products" => [
            %{
              "name" => "Cafe",
              "price" => 2500,
              "stock" => 100,
              "variants" => [
                %{"name" => "Chico", "price_delta" => -500},
                %{"name" => "Grande", "price_delta" => 700}
              ],
              "pickup_slots" => [
                %{"day_label" => "Lun 09–11", "hours" => "09:00–11:00"}
              ]
            },
            %{"name" => "Medialuna", "price" => 1200, "stock" => 100}
          ]
        }
      ],
      "buyers" => [
        %{"id" => "ana", "name" => "Ana Soto", "frequency_weight" => 3.0, "favorite_categories" => ["panaderia"], "review_probability" => 1.0},
        %{"id" => "ben", "name" => "Ben Diaz", "frequency_weight" => 2.0, "favorite_categories" => ["cafeteria"], "review_probability" => 1.0},
        %{"id" => "caro", "name" => "Caro Luna", "frequency_weight" => 2.0, "favorite_categories" => ["reposteria"], "review_probability" => 1.0}
      ],
      "reviews" => [
        %{"category" => "panaderia", "rating" => 5, "text" => "El mejor pan del edificio."},
        %{"category" => "reposteria", "rating" => 5, "text" => "La torta quedo espectacular."},
        %{"category" => "cafeteria", "rating" => 4, "text" => "Rico cafe, atencion amable."},
        %{"category" => nil, "rating" => 5, "text" => "Todo excelente, recomiendo."}
      ]
    }
  end

  defp run!(extra_opts \\ []) do
    opts =
      [
        inline_universe: inline_universe(),
        days: 3,
        orders_per_day: 8,
        io: :silent
      ]
      |> Keyword.merge(extra_opts)

    {:ok, summary} = Engine.run(opts)
    summary
  end

  describe "Engine.run/1 building the world" do
    test "creates the new stores and their owners" do
      run!()

      for slug <- ~w(sim-leads sim-upgrade sim-gold) do
        assert Repo.get_by(Store, slug: slug), "expected store #{slug} to exist"
      end

      # One sim owner per new store, all on the +5698####### format.
      sim_owners =
        Owner
        |> where([o], like(o.phone_e164, "+5698%"))
        |> Repo.all()

      assert length(sim_owners) == 3

      assert Enum.all?(sim_owners, fn o ->
               Regex.match?(~r/^\+5698\d{7}$/, o.phone_e164) and is_binary(o.display_name)
             end)
    end

    test "stores keep rating/review_count seeded at 0 (reviews recompute them) but set trust fields" do
      run!()
      store = Repo.get_by!(Store, slug: "sim-gold")

      # years_active is a trust field set via the internal changeset.
      assert store.years_active >= 0
      assert store.sales_count >= 0
      # rating starts at 0 from the builder; reviews may have lifted it, but the
      # gold store's count must equal its real reviews row count (recomputed).
      real_count =
        Review |> where([r], r.store_id == ^store.id) |> Repo.aggregate(:count)

      assert store.review_count == real_count
    end

    test "gold-tier store persists nested variants and pickup slots" do
      run!()
      store = Repo.get_by!(Store, slug: "sim-gold")
      assert store.tier == "gold"

      cafe =
        Product
        |> where([p], p.store_id == ^store.id and p.name == "Cafe")
        |> preload([:variants, :pickup_slots])
        |> Repo.one!()

      assert length(cafe.variants) == 2
      assert length(cafe.pickup_slots) == 1
    end
  end

  describe "Engine.run/1 day loop activity" do
    test "creates orders with backdated placed_at, all in the past and within the window" do
      summary = run!()

      orders = Repo.all(Order)
      assert length(orders) > 0
      assert summary.orders_total == length(orders)

      now = DateTime.utc_now()
      # 3-day window: nothing today/future, nothing older than ~4 days back.
      floor = DateTime.add(now, -4 * 86_400, :second)

      assert Enum.all?(orders, fn o ->
               DateTime.compare(o.placed_at, now) == :lt and
                 DateTime.compare(o.placed_at, floor) == :gt
             end)

      # Spread: orders land on more than one distinct day.
      distinct_days =
        orders
        |> Enum.map(&DateTime.to_date(&1.placed_at))
        |> Enum.uniq()

      assert length(distinct_days) >= 2

      # Plausible hours 09:00–21:00.
      assert Enum.all?(orders, fn o -> o.placed_at.hour in 9..20 end)
    end

    test "some orders progress to delivered" do
      summary = run!()
      delivered = Map.get(summary.orders_by_status, "delivered", 0)
      assert delivered > 0, "expected at least one delivered order, got #{inspect(summary.orders_by_status)}"
    end

    test "at least one review is created and the store rating is recomputed > 0" do
      summary = run!()
      assert summary.reviews >= 1

      # Find a store that actually received reviews and confirm its denormalized
      # rating was recomputed above zero (reviews drive rating, not the builder).
      reviewed_store_id =
        Review
        |> select([r], r.store_id)
        |> limit(1)
        |> Repo.one()

      assert reviewed_store_id
      store = Repo.get!(Store, reviewed_store_id)
      assert Decimal.compare(store.rating, Decimal.new(0)) == :gt
      assert store.review_count >= 1
    end

    test "reviews carry the sim-buyer token and are backdated" do
      run!()

      reviews = Repo.all(Review)
      assert reviews != []

      assert Enum.all?(reviews, fn r ->
               is_binary(r.cart_token) and String.starts_with?(r.cart_token, "sim-buyer-")
             end)

      now = DateTime.utc_now()
      assert Enum.all?(reviews, fn r -> DateTime.compare(r.placed_at, now) == :lt end)
    end
  end

  describe "pains" do
    test "product_limit_upgrade: the 11th product is rejected, then the store goes gold with >10 products" do
      summary = run!()

      store = Repo.get_by!(Store, slug: "sim-upgrade")
      assert store.tier == "gold"

      product_count =
        Product |> where([p], p.store_id == ^store.id) |> Repo.aggregate(:count)

      assert product_count > 10, "expected >10 products after upgrade, got #{product_count}"

      # The limit was actually hit (the blocked 11th attempt) and an upgrade ran.
      assert summary.limit_hits >= 1
      assert summary.upgrades >= 1
    end

    test "leads_exhausted: the store records blocked attempts after its cap is spent" do
      # Bump volume so the exhausted store certainly sees > 4 attempts.
      summary = run!(orders_per_day: 14)

      assert summary.blocked_exhausted >= 5,
             "expected >= 5 exhausted blocks, got #{summary.blocked_exhausted}"

      # The seeded store is the one that blocks: its leads should be at/over cap.
      store = Repo.get_by!(Store, slug: "sim-leads")
      assert store.leads_period == Plans.current_period()
      assert store.leads_used >= store.leads_cap
    end
  end

  describe "determinism and reset" do
    test "the same universe + opts builds the same order count twice (after reset)" do
      summary1 = run!()
      # Reset purges everything sim, then rebuilds from the same seed.
      summary2 = run!(reset: true)

      assert summary2.orders_total == summary1.orders_total
      assert summary2.reviews == summary1.reviews
    end

    test "reset purges prior sim stores/owners so re-running stays clean (no slug collisions)" do
      run!()

      stores_before = Repo.aggregate(from(s in Store, where: like(s.slug, "sim-%")), :count)
      owners_before = Repo.aggregate(from(o in Owner, where: like(o.phone_e164, "+5698%")), :count)

      # Re-run with reset: counts must not grow (idempotent rebuild).
      run!(reset: true)

      stores_after = Repo.aggregate(from(s in Store, where: like(s.slug, "sim-%")), :count)
      owners_after = Repo.aggregate(from(o in Owner, where: like(o.phone_e164, "+5698%")), :count)

      assert stores_after == stores_before
      assert owners_after == owners_before
    end

    test "reset cleans sim activity off an EXISTING store and recomputes its rating" do
      # Seed a pre-existing (non-sim) store with one real review, like a demo store.
      {:ok, existing} =
        %Store{}
        |> Store.changeset(%{slug: "demo-existing-sim", name: "Demo existente"})
        |> Repo.insert()

      {:ok, _} =
        %Review{}
        |> Review.changeset(%{
          store_id: existing.id,
          author_name: "Vecino Real",
          author_initials: "VR",
          rating: 4,
          text: "Reseña real previa.",
          placed_at: DateTime.utc_now() |> DateTime.truncate(:second)
        })
        |> Repo.insert()

      {:ok, _} = MyoningApi.Storefront.recompute_store_rating(Repo, existing)
      baseline = Repo.get!(Store, existing.id)
      assert baseline.review_count == 1

      # A universe that references this slug as an EXISTING store, with sim
      # activity attached, then a reset.
      universe =
        inline_universe()
        |> Map.update!("stores", fn stores ->
          stores ++ [%{"slug" => "demo-existing-sim", "name" => "Demo existente", "existing" => true, "category" => "panaderia", "activity_weight" => 4.0}]
        end)

      {:ok, _} = Engine.run(inline_universe: universe, days: 3, orders_per_day: 6, io: :silent)

      # Reset should drop only the sim review/orders and recompute back to the
      # one real review — never touching the existing store row itself.
      {:ok, _} = Engine.run(inline_universe: universe, days: 3, orders_per_day: 6, reset: true, io: :silent)

      after_reset = Repo.get!(Store, existing.id)
      assert Repo.get(Store, existing.id), "existing store must survive reset"
      assert after_reset.review_count == 1, "sim reviews should be purged, real review kept"

      sim_orders_left =
        Order
        |> where([o], o.store_id == ^existing.id and like(o.cart_token, "sim-buyer-%"))
        |> Repo.aggregate(:count)

      assert sim_orders_left == 0
    end
  end
end
