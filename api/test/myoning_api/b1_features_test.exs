defmodule MyoningApi.B1FeaturesTest do
  @moduledoc """
  Context-level tests for feature block B1:
    (a) owner order notification (WhatsApp UTILITY template, fail-soft, dedup-aware),
    (b) pause store (hidden from the Vitrina, ordering blocked end to end),
    (c) owner-editable variants + pickup slots (gated by the store's plan tier).

  WhatsApp is stubbed (MyoningApi.WhatsappStub via :whatsapp_impl) and order
  notifications run inline in test (:notify_inline), so the stub messages the
  test process directly — assertions are deterministic.
  """
  use MyoningApi.DataCase

  alias MyoningApi.{Factory, Orders, Plans, Repo, Storefront}
  alias MyoningApi.Storefront.{Product, ProductPickupSlot, ProductVariant}

  setup do
    store =
      Factory.insert_store(%{
        name: "Panadería",
        slug: "pan-#{Factory.uniq()}",
        whatsapp_phone: "+56911112222"
      })

    %{store: store}
  end

  # ---- (a) owner order notification ------------------------------------

  describe "owner order notification" do
    test "a recorded order sends a WhatsApp heads-up with item + total labels", %{store: store} do
      # 3 units × $1.500 = $4.500 → labels "3 ítems" / "$4.500".
      assert {:ok, _order} =
               Orders.create_from_cart(store, "notify-tok", [cart_item("Pan", 1500, 3)])

      assert_received {:wa_order_notification, "+56911112222",
                       %{store_name: "Panadería", items_label: "3 ítems", total_label: "$4.500"}}
    end

    test "the notification routes to :wa_override_phone when set", %{store: store} do
      Application.put_env(:myoning_api, :wa_override_phone, "+56900000000")
      on_exit(fn -> Application.delete_env(:myoning_api, :wa_override_phone) end)

      assert {:ok, _} = Orders.create_from_cart(store, "ovr-tok", [cart_item("Pan", 1500, 3)])

      assert_received {:wa_order_notification, "+56900000000", _data}
    end

    test "no template configured → no notification (dormant feature)", %{store: store} do
      original = Application.get_env(:myoning_api, :whatsapp)
      Application.put_env(:myoning_api, :whatsapp, [])
      on_exit(fn -> Application.put_env(:myoning_api, :whatsapp, original) end)

      assert {:ok, _} = Orders.create_from_cart(store, "no-tpl-tok", [cart_item("Pan", 1500, 3)])

      refute_received {:wa_order_notification, _phone, _data}
    end

    test "a deduped double-tap does NOT re-notify", %{store: store} do
      token = "dedup-notify-#{Factory.uniq()}"
      items = [cart_item("Pan", 1500, 3)]

      {:ok, o1} = Orders.create_from_cart(store, token, items)
      assert_received {:wa_order_notification, _phone, _data}

      # Same cart, same window → reuses the order, no second notification.
      {:ok, o2} = Orders.create_from_cart(store, token, items)
      assert o1.id == o2.id
      refute_received {:wa_order_notification, _phone, _data}
    end

    test "a blocked order (paused / exhausted) does NOT notify", %{store: store} do
      {:ok, paused} = MyoningApi.Owner.set_paused(store, true)

      assert {:error, :paused} =
               Orders.create_from_cart(paused, "blk-tok", [cart_item("Pan", 1500, 3)])

      refute_received {:wa_order_notification, _phone, _data}

      # Now exhausted (not paused): same backstop, still no notification.
      {:ok, active} = MyoningApi.Owner.set_paused(paused, false)

      Repo.update!(
        Ecto.Changeset.change(active,
          leads_used: active.leads_cap,
          leads_period: Plans.current_period()
        )
      )

      assert {:error, :exhausted} =
               Orders.create_from_cart(active, "blk-tok-2", [cart_item("Pan", 1500, 3)])

      refute_received {:wa_order_notification, _phone, _data}
    end
  end

  # ---- (b) pause store -------------------------------------------------

  describe "pause store" do
    test "set_paused hides the store from the Vitrina and the directory", %{store: store} do
      # Give it a category so it qualifies for the directory in the first place.
      {:ok, store} = MyoningApi.Owner.update_store(store, %{"category" => "Panadería"})

      assert Enum.any?(Storefront.list_stores(), &(&1.id == store.id))
      assert Enum.any?(Storefront.directory_stores(), &(&1.id == store.id))

      {:ok, _} = MyoningApi.Owner.set_paused(store, true)

      refute Enum.any?(Storefront.list_stores(), &(&1.id == store.id))
      refute Enum.any?(Storefront.directory_stores(), &(&1.id == store.id))
    end

    test "create_from_cart returns {:error, :paused} on a paused store", %{store: store} do
      {:ok, paused} = MyoningApi.Owner.set_paused(store, true)

      assert {:error, :paused} =
               Orders.create_from_cart(paused, "p-tok", [cart_item("Pan", 1500, 1)])

      assert Orders.count_for_store(paused) == 0
    end

    test "reactivating restores both visibility and ordering", %{store: store} do
      {:ok, store} = MyoningApi.Owner.update_store(store, %{"category" => "Panadería"})
      {:ok, paused} = MyoningApi.Owner.set_paused(store, true)
      {:ok, active} = MyoningApi.Owner.set_paused(paused, false)

      assert Enum.any?(Storefront.list_stores(), &(&1.id == active.id))
      assert {:ok, _} = Orders.create_from_cart(active, "re-tok", [cart_item("Pan", 1500, 1)])
    end
  end

  # ---- (c) owner-editable variants + pickup slots ---------------------

  describe "variants + pickup slots (context)" do
    setup do
      owner = Factory.insert_owner()
      gold = Factory.insert_store(%{slug: "gold-#{Factory.uniq()}", owner_id: owner.id, tier: "gold"})
      silver = Factory.insert_store(%{slug: "slv-#{Factory.uniq()}", owner_id: owner.id, tier: "silver"})
      %{gold: gold, silver: silver}
    end

    test "gold create_product persists nested variants + slots with list-order positions", %{gold: gold} do
      attrs = %{
        "name" => "Torta",
        "price" => "20000",
        "variants" => %{
          "0" => %{"name" => "12 porciones", "price_delta" => "0", "in_stock" => "true"},
          "1" => %{"name" => "20 porciones", "price_delta" => "8000", "in_stock" => "true"}
        },
        "variants_sort" => ["0", "1"],
        "pickup_slots" => %{
          "0" => %{"day_label" => "Sáb 14 jun", "hours" => "17:00–19:00", "available" => "true"}
        },
        "pickup_slots_sort" => ["0"]
      }

      assert {:ok, product} = MyoningApi.Owner.create_product(gold, attrs)
      product = Repo.preload(product, [:variants, :pickup_slots])

      assert [v0, v1] = product.variants
      assert {v0.name, v0.position} == {"12 porciones", 0}
      assert {v1.name, v1.position, v1.price_delta} == {"20 porciones", 1, 8000}

      assert [s0] = product.pickup_slots
      assert {s0.day_label, s0.hours, s0.position} == {"Sáb 14 jun", "17:00–19:00", 0}
    end

    test "update_product with variants_drop deletes one and recompacts positions", %{gold: gold} do
      {:ok, product} =
        MyoningApi.Owner.create_product(gold, %{
          "name" => "Pan",
          "price" => "1500",
          "variants" => %{
            "0" => %{"name" => "Chico", "price_delta" => "0"},
            "1" => %{"name" => "Mediano", "price_delta" => "500"},
            "2" => %{"name" => "Grande", "price_delta" => "1000"}
          },
          "variants_sort" => ["0", "1", "2"]
        })

      assert length(Repo.preload(product, :variants).variants) == 3
      [_chico, mediano, grande] = Repo.preload(product, :variants).variants

      # Drop the middle one; keep the other two in place.
      attrs = %{
        "name" => "Pan",
        "price" => "1500",
        "variants" => %{
          "0" => %{"id" => mediano.id, "name" => mediano.name},
          "1" => %{"id" => grande.id, "name" => grande.name}
        },
        "variants_sort" => ["0", "1"],
        "variants_drop" => ["0"]
      }

      assert {:ok, _} = MyoningApi.Owner.update_product(gold, product.id, attrs)

      survivors = Repo.preload(Repo.get!(Product, product.id), :variants).variants
      assert length(survivors) == 1
      assert hd(survivors).name == "Grande"
      assert hd(survivors).position == 0
      # The dropped variant is gone from the DB (on_replace: :delete).
      assert Repo.get(ProductVariant, mediano.id) == nil
    end

    test "silver store IGNORES variant/slot params entirely", %{silver: silver} do
      attrs = %{
        "name" => "Galleta",
        "price" => "1000",
        "variants" => %{"0" => %{"name" => "Doble", "price_delta" => "500"}},
        "variants_sort" => ["0"],
        "pickup_slots" => %{"0" => %{"day_label" => "Hoy", "hours" => "18:00"}},
        "pickup_slots_sort" => ["0"]
      }

      assert {:ok, product} = MyoningApi.Owner.create_product(silver, attrs)
      product = Repo.preload(product, [:variants, :pickup_slots])

      assert product.name == "Galleta"
      assert product.variants == []
      assert product.pickup_slots == []
      assert Repo.aggregate(ProductVariant, :count) == 0
      assert Repo.aggregate(ProductPickupSlot, :count) == 0
    end

    test "silver store ignores variant params on UPDATE too (atom-key payload)", %{silver: silver} do
      {:ok, product} = MyoningApi.Owner.create_product(silver, %{"name" => "Queque", "price" => "3000"})

      # Atom-keyed payload must be gated just like the string-keyed one.
      attrs = %{
        name: "Queque",
        price: "3000",
        variants: %{"0" => %{"name" => "Limón", "price_delta" => "0"}},
        variants_sort: ["0"]
      }

      assert {:ok, _} = MyoningApi.Owner.update_product(silver, product.id, attrs)
      assert Repo.preload(Repo.get!(Product, product.id), :variants).variants == []
      assert Repo.aggregate(ProductVariant, :count) == 0
    end

    test "existing non-variant flows stay untouched (no keys → no assoc churn)", %{gold: gold} do
      v = Factory.insert_variant(Factory.insert_product(gold, %{name: "Base"}), %{name: "Keep me"})
      product = Repo.get!(Product, v.product_id)

      # A plain edit with no variant keys must not wipe the existing variant.
      assert {:ok, _} = MyoningApi.Owner.update_product(gold, product.id, %{"name" => "Renamed"})

      reloaded = Repo.preload(Repo.get!(Product, product.id), :variants)
      assert reloaded.name == "Renamed"
      assert [%ProductVariant{name: "Keep me"}] = reloaded.variants
    end
  end

  # A minimal Cart item map (matches MyoningApi.Cart's shape).
  defp cart_item(name, price, qty) do
    %{
      key: name,
      product_id: Ecto.UUID.generate(),
      name: name,
      price: price,
      qty: qty,
      variant_id: nil,
      variant_name: nil,
      price_delta: 0,
      slot_label: nil
    }
  end
end
