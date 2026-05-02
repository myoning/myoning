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
end
