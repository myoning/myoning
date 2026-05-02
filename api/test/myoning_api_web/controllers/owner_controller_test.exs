defmodule MyoningApiWeb.OwnerControllerTest do
  use MyoningApiWeb.ConnCase, async: true

  alias MyoningApi.Owner

  describe "GET /api/owner/me" do
    test "401 without a JWT", %{conn: conn} do
      conn = get(conn, "/api/owner/me")
      assert json_response(conn, 401)["error"] == "unauthorized"
    end

    test "returns the owner with empty stores list when fresh", %{conn: conn} do
      {conn, owner} = login_owner(conn, %{phone_e164: "+56966660001"})
      conn = get(conn, "/api/owner/me")
      body = json_response(conn, 200)
      assert body["owner"]["id"] == owner.id
      assert body["stores"] == []
    end

    test "returns the owner's stores with product counts", %{conn: conn} do
      {conn, owner} = login_owner(conn, %{phone_e164: "+56966660002"})

      {:ok, store} =
        Owner.create_store(owner, %{"slug" => "owners-shop", "name" => "Mi Tienda"})

      {:ok, _} = Owner.create_product(store, %{"name" => "Producto 1", "price" => 1000})
      {:ok, _} = Owner.create_product(store, %{"name" => "Producto 2", "price" => 2000})

      conn = get(conn, "/api/owner/me")
      body = json_response(conn, 200)
      assert [s] = body["stores"]
      assert s["slug"] == "owners-shop"
      assert s["product_count"] == 2
    end
  end

  describe "POST /api/owner/stores" do
    test "401 without a JWT", %{conn: conn} do
      conn = post(conn, "/api/owner/stores", %{"slug" => "x", "name" => "X"})
      assert json_response(conn, 401)["error"] == "unauthorized"
    end

    test "creates a store and defaults whatsapp_phone to the owner's phone", %{conn: conn} do
      {conn, owner} = login_owner(conn, %{phone_e164: "+56966660003"})
      conn = post(conn, "/api/owner/stores", %{"slug" => "fresh", "name" => "Fresh"})
      body = json_response(conn, 201)
      assert body["data"]["slug"] == "fresh"
      assert body["data"]["whatsapp_phone"] == owner.phone_e164
    end

    test "422 when slug is invalid", %{conn: conn} do
      {conn, _} = login_owner(conn, %{phone_e164: "+56966660004"})
      conn = post(conn, "/api/owner/stores", %{"slug" => "Bad Slug!", "name" => "X"})
      body = json_response(conn, 422)
      assert body["error"] == "invalid"
      assert body["details"]["slug"]
    end
  end

  describe "GET /api/owner/stores/:store_id/products" do
    test "lists products for a store the caller owns", %{conn: conn} do
      {conn, owner} = login_owner(conn, %{phone_e164: "+56966660005"})

      {:ok, store} =
        Owner.create_store(owner, %{"slug" => "with-prods", "name" => "WithProds"})

      {:ok, _} = Owner.create_product(store, %{"name" => "Galleta", "price" => 500})

      conn = get(conn, "/api/owner/stores/#{store.id}/products")
      body = json_response(conn, 200)
      assert [p] = body["data"]
      assert p["name"] == "Galleta"
    end

    test "403 when the store belongs to someone else", %{conn: conn} do
      {_, alice} = login_owner(Phoenix.ConnTest.build_conn(), %{phone_e164: "+56966660006"})

      {:ok, store} =
        Owner.create_store(alice, %{"slug" => "alice-shop", "name" => "Alice"})

      {conn, _bob} = login_owner(conn, %{phone_e164: "+56966660007"})
      conn = get(conn, "/api/owner/stores/#{store.id}/products")
      assert json_response(conn, 403)["error"] == "forbidden"
    end
  end
end
