defmodule MyoningApi.OwnerTest do
  use MyoningApi.DataCase, async: true

  alias MyoningApi.{Owner, Repo}
  alias MyoningApi.Auth.Owner, as: AuthOwner
  alias MyoningApi.Storefront.Store

  defp insert_owner(phone) do
    {:ok, owner} =
      %AuthOwner{}
      |> AuthOwner.changeset(%{phone_e164: phone})
      |> Repo.insert()

    owner
  end

  describe "create_store/2" do
    test "auto-fills whatsapp_phone with the owner's phone" do
      owner = insert_owner("+56988880001")

      {:ok, store} =
        Owner.create_store(owner, %{"slug" => "vero", "name" => "Las tortas de Vero"})

      assert store.whatsapp_phone == owner.phone_e164
      assert store.owner_id == owner.id
    end

    test "respects an explicit whatsapp_phone if provided" do
      owner = insert_owner("+56988880002")

      {:ok, store} =
        Owner.create_store(owner, %{
          "slug" => "vero2",
          "name" => "Las tortas de Vero",
          "whatsapp_phone" => "+56911112222"
        })

      assert store.whatsapp_phone == "+56911112222"
    end

    test "rejects duplicate slugs across owners" do
      a = insert_owner("+56988880003")
      b = insert_owner("+56988880004")

      {:ok, _} = Owner.create_store(a, %{"slug" => "shared", "name" => "A"})

      assert {:error, changeset} =
               Owner.create_store(b, %{"slug" => "shared", "name" => "B"})

      assert {"has already been taken", _} = changeset.errors[:slug]
    end
  end

  describe "get_owned_store/2" do
    test "returns the store when the owner matches" do
      owner = insert_owner("+56988880005")
      {:ok, store} = Owner.create_store(owner, %{"slug" => "mine-shop", "name" => "Mine"})
      assert {:ok, fetched} = Owner.get_owned_store(owner, store.id)
      assert fetched.id == store.id
    end

    test "returns :forbidden when the store belongs to someone else" do
      a = insert_owner("+56988880006")
      b = insert_owner("+56988880007")
      {:ok, store} = Owner.create_store(a, %{"slug" => "alice-shop", "name" => "A"})
      assert {:error, :forbidden} = Owner.get_owned_store(b, store.id)
    end

    test "returns :not_found for an unknown id" do
      owner = insert_owner("+56988880008")
      assert {:error, :not_found} =
               Owner.get_owned_store(owner, "00000000-0000-0000-0000-000000000000")
    end
  end

  describe "me_dashboard/1" do
    test "returns owner + their stores with product counts" do
      owner = insert_owner("+56988880009")

      {:ok, store} =
        Owner.create_store(owner, %{"slug" => "with-products", "name" => "With"})

      {:ok, _} =
        Owner.create_product(store, %{
          "name" => "Galleta",
          "price" => 1500
        })

      %{owner: ^owner, stores: [s]} = Owner.me_dashboard(owner)
      assert s.product_count == 1
      assert s.id == store.id
    end

    test "owner with no stores yields an empty list" do
      owner = insert_owner("+56988880010")
      %{owner: ^owner, stores: []} = Owner.me_dashboard(owner)
    end
  end

  describe "update_product/3" do
    test "updates a product in the owner's store" do
      owner = insert_owner("+56988880011")
      {:ok, store} = Owner.create_store(owner, %{"slug" => "upd-shop", "name" => "Upd"})
      {:ok, product} = Owner.create_product(store, %{"name" => "Galleta", "price" => 1500})

      assert {:ok, updated} =
               Owner.update_product(store, product.id, %{"price" => 2000, "status" => "soldout"})

      assert updated.price == 2000
      assert updated.status == "soldout"
    end

    test "forbids editing a product from another owner's store" do
      a = insert_owner("+56988880012")
      b = insert_owner("+56988880013")
      {:ok, sa} = Owner.create_store(a, %{"slug" => "a-shop", "name" => "A"})
      {:ok, sb} = Owner.create_store(b, %{"slug" => "b-shop", "name" => "B"})
      {:ok, product} = Owner.create_product(sa, %{"name" => "X", "price" => 1000})

      assert {:error, :forbidden} = Owner.update_product(sb, product.id, %{"price" => 9})
    end

    test "not_found for an unknown product id" do
      owner = insert_owner("+56988880014")
      {:ok, store} = Owner.create_store(owner, %{"slug" => "nf-shop", "name" => "NF"})

      assert {:error, :not_found} =
               Owner.update_product(store, "00000000-0000-0000-0000-000000000000", %{"price" => 1})
    end

    test "invalid attrs return a changeset error" do
      owner = insert_owner("+56988880015")
      {:ok, store} = Owner.create_store(owner, %{"slug" => "inv-shop", "name" => "Inv"})
      {:ok, product} = Owner.create_product(store, %{"name" => "X", "price" => 1000})

      assert {:error, %Ecto.Changeset{}} =
               Owner.update_product(store, product.id, %{"price" => -5})
    end
  end

  describe "delete_product/2" do
    test "deletes a product in the owner's store" do
      owner = insert_owner("+56988880016")
      {:ok, store} = Owner.create_store(owner, %{"slug" => "del-shop", "name" => "Del"})
      {:ok, product} = Owner.create_product(store, %{"name" => "X", "price" => 1000})

      assert {:ok, _} = Owner.delete_product(store, product.id)
      assert Owner.list_products(store) == []
    end

    test "forbids deleting another owner's product" do
      a = insert_owner("+56988880017")
      b = insert_owner("+56988880018")
      {:ok, sa} = Owner.create_store(a, %{"slug" => "a2-shop", "name" => "A"})
      {:ok, sb} = Owner.create_store(b, %{"slug" => "b2-shop", "name" => "B"})
      {:ok, product} = Owner.create_product(sa, %{"name" => "X", "price" => 1000})

      assert {:error, :forbidden} = Owner.delete_product(sb, product.id)
    end
  end

  describe "update_store/2" do
    test "updates store settings" do
      owner = insert_owner("+56988880019")
      {:ok, store} = Owner.create_store(owner, %{"slug" => "set-shop", "name" => "Set"})

      assert {:ok, updated} =
               Owner.update_store(store, %{"name" => "Nuevo nombre", "city" => "Providencia"})

      assert updated.name == "Nuevo nombre"
      assert updated.city == "Providencia"
    end

    test "rejects an invalid slug" do
      owner = insert_owner("+56988880020")
      {:ok, store} = Owner.create_store(owner, %{"slug" => "valid-shop", "name" => "V"})

      assert {:error, %Ecto.Changeset{}} =
               Owner.update_store(store, %{"slug" => "BAD SLUG"})
    end
  end
end
