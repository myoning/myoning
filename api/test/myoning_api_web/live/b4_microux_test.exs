defmodule MyoningApiWeb.B4MicrouxTest do
  use MyoningApiWeb.ConnCase

  alias MyoningApi.Repo
  alias MyoningApi.Factory

  # Test 1: Language switcher on DirectoryLive
  test "GET / shows language switcher with correct href and label", %{conn: conn} do
    # Default: should show EN link
    conn = get(conn, "/")
    html = html_response(conn, 200)
    assert html =~ "?lang=en"
    assert html =~ ~r/>\s*EN\s*</

    # With accept-language en: should show ES link
    conn = build_conn()
    conn = put_req_header(conn, "accept-language", "en")
    conn = get(conn, "/")
    html = html_response(conn, 200)
    assert html =~ "?lang=es"
    assert html =~ ~r/>\s*ES\s*</
  end

  # Test 2: Owner display name in DashboardLive
  test "logged-in owner can save display name on /admin", %{conn: conn} do
    owner = Factory.insert_owner()
    {conn, _owner} = log_in_owner_session(conn, owner)

    {:ok, view, _html} = live(conn, ~p"/admin")

    # Submit the form with a display name
    result =
      view
      |> form("form[phx-submit='save-name']", %{"display_name" => "Vero"})
      |> render_submit()

    # Assert flash message
    assert result =~ "Guardamos tu nombre."

    # Assert the name appears in render
    assert render(view) =~ "Vero"

    # Assert it was persisted in the database
    updated_owner = Repo.get(MyoningApi.Auth.Owner, owner.id)
    assert updated_owner.display_name == "Vero"
  end

  # Test 3: Upgrade CTA shown in prod (allow_free_upgrade: false)
  test "metrics shows upgrade CTA when not free_upgrade and tier != diamond", %{conn: conn} do
    owner = Factory.insert_owner()
    store = Factory.insert_store(%{owner_id: owner.id, tier: "gold"})
    {conn, _owner} = log_in_owner_session(conn, owner)

    # Disable free_upgrade for this test
    on_exit(fn -> Application.put_env(:myoning_api, :allow_free_upgrade, true) end)
    Application.put_env(:myoning_api, :allow_free_upgrade, false)

    {:ok, _view, html} = live(conn, ~p"/admin/#{store.slug}/metrics")

    # Should contain wa.me link
    assert html =~ "wa.me/56936641207"
    # Should contain upgrade CTA text
    assert html =~ "mejorar tu plan"
    # Should NOT contain the SOLO STG badge
    refute html =~ "SOLO STG"
  end

  # Test 4: Metrics does NOT show upgrade CTA when free_upgrade is true
  test "metrics does not show upgrade CTA when free_upgrade is enabled", %{conn: conn} do
    owner = Factory.insert_owner()
    store = Factory.insert_store(%{owner_id: owner.id, tier: "gold"})
    {conn, _owner} = log_in_owner_session(conn, owner)

    # free_upgrade is true by default in test config
    {:ok, _view, html} = live(conn, ~p"/admin/#{store.slug}/metrics")

    # Should NOT contain wa.me link
    refute html =~ "wa.me/56936641207"
  end
end
