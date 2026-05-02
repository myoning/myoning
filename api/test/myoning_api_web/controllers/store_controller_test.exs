defmodule MyoningApiWeb.StoreControllerTest do
  use MyoningApiWeb.ConnCase, async: true

  alias MyoningApi.{Owner, Repo}
  alias MyoningApi.Auth.Owner, as: AuthOwner

  defp seed_store(slug) do
    {:ok, owner} =
      %AuthOwner{}
      |> AuthOwner.changeset(%{phone_e164: "+56977770001"})
      |> Repo.insert()

    {:ok, store} =
      Owner.create_store(owner, %{"slug" => slug, "name" => "Tienda " <> slug})

    store
  end

  describe "GET /api/stores/:slug" do
    test "returns the store payload when the slug exists", %{conn: conn} do
      seed_store("happy-store")
      conn = get(conn, "/api/stores/happy-store")
      body = json_response(conn, 200)
      assert body["data"]["slug"] == "happy-store"
      assert body["data"]["name"] == "Tienda happy-store"
    end

    test "returns 404 for unknown slugs", %{conn: conn} do
      conn = get(conn, "/api/stores/never")
      assert json_response(conn, 404)["error"] == "not_found"
    end
  end

  describe "GET /api/stores/:slug/available" do
    test "true for an unused well-formed slug", %{conn: conn} do
      conn = get(conn, "/api/stores/fresh-one/available")
      body = json_response(conn, 200)
      assert body["available"] == true
      assert body["slug"] == "fresh-one"
    end

    test "false for a taken slug", %{conn: conn} do
      seed_store("already-taken")
      conn = get(conn, "/api/stores/already-taken/available")
      assert json_response(conn, 200)["available"] == false
    end

    test "false for a malformed slug", %{conn: conn} do
      conn = get(conn, "/api/stores/Bad_Slug/available")
      assert json_response(conn, 200)["available"] == false
    end
  end
end
