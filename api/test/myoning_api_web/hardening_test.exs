defmodule MyoningApiWeb.HardeningTest do
  @moduledoc """
  Audit batch 3: CSS-injection allowlists, owner session revocation,
  proxy-header trust, cart keying/expiry, and the directory snapshot cache.
  """
  use MyoningApiWeb.ConnCase

  alias MyoningApi.{Auth, Cart, Factory, Storefront}
  alias MyoningApi.Storefront.{Product, Store}

  describe "SafeStyle: values interpolated into inline CSS" do
    test "product rejects an image_url that breaks out of url('…')" do
      evil = "/x.jpg'); position:fixed; background:url('https://evil/a.png"

      cs =
        Product.changeset(%Product{}, %{
          store_id: Ecto.UUID.generate(),
          name: "X",
          price: 1000,
          image_url: evil
        })

      refute cs.valid?
      assert cs.errors[:image_url]
    end

    test "product accepts uploads paths and clean https URLs (with query)" do
      for ok <- [
            "/uploads/abc-123.webp",
            "https://images.unsplash.com/photo-1?w=640&h=640&fit=crop&q=72&auto=format"
          ] do
        cs =
          Product.changeset(%Product{}, %{
            store_id: Ecto.UUID.generate(),
            name: "X",
            price: 1000,
            image_url: ok
          })

        assert cs.valid?, "expected #{ok} to be accepted"
      end
    end

    test "product gradient only takes hex colors" do
      base = %{store_id: Ecto.UUID.generate(), name: "X", price: 1000}

      assert Product.changeset(%Product{}, Map.put(base, :gradient, ["#F5E1C8", "#E7C9A0"])).valid?

      cs = Product.changeset(%Product{}, Map.put(base, :gradient, ["#fff", "url('https://evil')"]))
      refute cs.valid?
      assert cs.errors[:gradient]
    end

    test "store owner_changeset rejects a hostile image_url" do
      cs = Store.owner_changeset(%Store{}, %{"name" => "X", "slug" => "ok-slug", "image_url" => "/uploads/a.jpg'); ("})
      refute cs.valid?
      assert cs.errors[:image_url]
    end
  end

  describe "owner session revocation" do
    test "rotating the session token kills issued cookies", %{conn: conn} do
      owner = Factory.insert_owner()
      {conn, owner} = log_in_owner_session(conn, owner)

      # Cookie works…
      {:ok, _view, html} = live(conn, ~p"/admin")
      assert html =~ "Mis tiendas"

      # …until the token rotates ("sign out everywhere").
      Auth.rotate_session_token(owner)
      assert {:error, {:redirect, %{to: "/admin/login"}}} = live(conn, ~p"/admin")
    end

    test "a session without the token (pre-rotation cookie shape) is rejected", %{conn: conn} do
      owner = Auth.ensure_session_token(Factory.insert_owner())
      conn = Plug.Test.init_test_session(conn, %{"owner_id" => owner.id})

      assert {:error, {:redirect, %{to: "/admin/login"}}} = live(conn, ~p"/admin")
    end
  end

  # ClientIP's trust model is pinned in client_ip_test.exs.

  describe "cart keying + expiry" do
    test "cart survives a slug rename (keyed by store id, not slug)" do
      owner = Factory.insert_owner()
      store = Factory.insert_store(%{slug: "carro-#{Factory.uniq()}", owner_id: owner.id})
      token = "cart-#{Factory.uniq()}"

      Cart.add(token, store.id, %{
        key: "k",
        product_id: Ecto.UUID.generate(),
        name: "Pan",
        price: 1000,
        qty: 1,
        variant_id: nil,
        variant_name: nil,
        price_delta: 0,
        slot_label: nil
      })

      {:ok, renamed} = MyoningApi.Owner.change_slug(store, "renombrada-#{Factory.uniq()}")
      assert [%{name: "Pan"}] = Cart.items(token, renamed.id)
    end

    test "prune drops carts idle beyond the max age" do
      stale_key = {"stale-#{Factory.uniq()}", Ecto.UUID.generate()}
      old = System.system_time(:second) - 60 * 60 * 72
      :ets.insert(:myoning_carts, {stale_key, [%{qty: 1}], old})

      fresh_token = "fresh-#{Factory.uniq()}"
      fresh_store = Ecto.UUID.generate()

      Cart.add(fresh_token, fresh_store, %{
        key: "k",
        product_id: Ecto.UUID.generate(),
        name: "Vivo",
        price: 1000,
        qty: 1,
        variant_id: nil,
        variant_name: nil,
        price_delta: 0,
        slot_label: nil
      })

      assert Cart.prune_older_than() >= 1
      assert :ets.lookup(:myoning_carts, stale_key) == []
      assert [%{name: "Vivo"}] = Cart.items(fresh_token, fresh_store)
    end
  end

  describe "directory snapshot cache" do
    test "serves the cached snapshot inside the TTL, fresh data after a flush" do
      :persistent_term.erase({MyoningApi.Storefront, :directory_snapshot})
      Application.put_env(:myoning_api, :directory_cache_ttl_ms, 60_000)

      on_exit(fn ->
        Application.put_env(:myoning_api, :directory_cache_ttl_ms, 0)
        :persistent_term.erase({MyoningApi.Storefront, :directory_snapshot})
      end)

      _warm = Storefront.directory_stores()
      late = Factory.insert_store(%{slug: "tarde-#{Factory.uniq()}"})

      # Cache hit: the just-inserted store is not visible yet…
      refute Enum.any?(Storefront.directory_stores(), &(&1.id == late.id))

      # …and shows up once the snapshot is flushed.
      :persistent_term.erase({MyoningApi.Storefront, :directory_snapshot})
      assert Enum.any?(Storefront.directory_stores(), &(&1.id == late.id))
    end
  end
end
