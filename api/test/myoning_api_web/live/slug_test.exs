defmodule MyoningApiWeb.SlugTest do
  @moduledoc "Editable slugs: rename keeps orders (by id), moving window, bounce, cooldown, reuse."
  use MyoningApiWeb.ConnCase

  alias MyoningApi.{Factory, Orders, Owner, Repo, Storefront}

  setup do
    owner = Factory.insert_owner()
    store = Factory.insert_store(%{name: "Vero", slug: "vero#{Factory.uniq()}", owner_id: owner.id})
    %{owner: owner, store: store}
  end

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

  describe "Owner.change_slug" do
    test "renames: new is active, old is moving, orders stay (tied to id)", %{store: store} do
      {:ok, _} = Orders.create_from_cart(store, "tok", [cart_item("Torta", 1000, 1)])
      new = "tortas-#{Factory.uniq()}"

      {:ok, s} = Owner.change_slug(store, new)

      assert s.slug == new
      assert s.former_slug == store.slug
      assert {:active, _} = Storefront.resolve_slug(new)
      assert {:moving, moved} = Storefront.resolve_slug(store.slug)
      assert moved.id == store.id
      assert Orders.count_for_store(s) == 1
    end

    test "can bounce back to the previous slug even within cooldown", %{store: store} do
      new = "tortas-#{Factory.uniq()}"
      {:ok, s} = Owner.change_slug(store, new)
      {:ok, back} = Owner.change_slug(s, store.slug)

      assert back.slug == store.slug
      assert back.former_slug == new
    end

    test "a third brand-new slug is blocked during the 30-day cooldown", %{store: store} do
      {:ok, s} = Owner.change_slug(store, "tortas-#{Factory.uniq()}")
      assert {:error, :cooldown} = Owner.change_slug(s, "otro-#{Factory.uniq()}")
    end

    test "rejects a slug currently used by another store", %{store: store} do
      other = Factory.insert_store(%{slug: "ocupado-#{Factory.uniq()}"})
      assert {:error, :taken} = Owner.change_slug(store, other.slug)
    end

    test "rejects reserved or malformed slugs", %{store: store} do
      assert {:error, :invalid} = Owner.change_slug(store, "admin")
      assert {:error, :invalid} = Owner.change_slug(store, "a")
    end

    test "after the window the old slug frees and can be reused", %{store: store} do
      old = store.slug
      {:ok, s} = Owner.change_slug(store, "tortas-#{Factory.uniq()}")

      past = DateTime.utc_now() |> DateTime.add(-1, :second) |> DateTime.truncate(:second)
      Repo.update!(Ecto.Changeset.change(s, former_slug_until: past))

      assert Storefront.resolve_slug(old) == :not_found

      other = Factory.insert_store(%{slug: "x-#{Factory.uniq()}"})
      assert {:ok, taken} = Owner.change_slug(other, old)
      assert taken.slug == old
    end
  end

  describe "parked-slug protection (no squatting a moving window)" do
    test "create_store rejects a slug parked in another store's window", %{store: store} do
      old = store.slug
      {:ok, _} = Owner.change_slug(store, "tortas-#{Factory.uniq()}")

      squatter = Factory.insert_owner()

      assert {:error, %Ecto.Changeset{} = cs} =
               Owner.create_store(squatter, %{"slug" => old, "name" => "Okupa"})

      assert cs.errors[:slug]
      # The mover's redirect stays intact.
      assert {:moving, moved} = Storefront.resolve_slug(old)
      assert moved.id == store.id
    end

    test "once the window expires the slug can be claimed by a new store", %{store: store} do
      old = store.slug
      {:ok, s} = Owner.change_slug(store, "tortas-#{Factory.uniq()}")

      past = DateTime.utc_now() |> DateTime.add(-1, :second) |> DateTime.truncate(:second)
      Repo.update!(Ecto.Changeset.change(s, former_slug_until: past))

      newcomer = Factory.insert_owner()
      assert {:ok, claimed} = Owner.create_store(newcomer, %{"slug" => old, "name" => "Nueva"})
      assert claimed.slug == old
    end

    test "slug_available? counts parked, reserved and malformed slugs as unavailable", %{store: store} do
      old = store.slug
      {:ok, _} = Owner.change_slug(store, "tortas-#{Factory.uniq()}")

      refute Storefront.slug_available?(old)
      refute Storefront.slug_available?("category")
      refute Storefront.slug_available?("ab-")
      assert Storefront.slug_available?("libre-#{Factory.uniq()}")
    end

    test "the changeset rejects a trailing hyphen" do
      cs = MyoningApi.Storefront.Store.changeset(%MyoningApi.Storefront.Store{}, %{name: "X", slug: "ab-"})
      refute cs.valid?
      assert cs.errors[:slug]
    end
  end

  describe "storefront moving page" do
    test "the old link shows the 'se mudó' page linking to the new store", %{conn: conn, store: store} do
      old = store.slug
      {:ok, s} = Owner.change_slug(store, "tortas-#{Factory.uniq()}")

      {:ok, _view, html} = live(conn, ~p"/#{old}")
      assert html =~ "Esta tienda se mudó"
      assert html =~ ~s|href="/#{s.slug}"|
    end
  end

  describe "Ajustes link editor" do
    setup %{conn: conn, owner: owner} do
      {conn, _owner} = log_in_owner_session(conn, owner)
      %{conn: conn}
    end

    test "owner renames the link from the Ajustes form", %{conn: conn, store: store} do
      {:ok, view, _} = live(conn, ~p"/admin/#{store.slug}/settings")
      view |> element("button", "Cambiar") |> render_click()

      new = "nuevo-#{Factory.uniq()}"

      view
      |> form("form[phx-submit='save-link']", %{"new_slug" => new})
      |> render_submit()

      assert_redirect(view, ~p"/admin/#{new}/settings")
      assert Storefront.get_store_by_slug(new).id == store.id
    end
  end
end
