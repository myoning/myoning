defmodule MyoningApiWeb.OwnerController do
  @moduledoc """
  GET /api/owner/me — single round-trip dashboard for the admin shell.

  Auth: Bearer JWT.
  Body: none.
  Response: {"owner": {...}, "stores": [{...store..., "product_count": n}]}
  Used by: Flutter `OwnerApi.loadMe`.
  Contract: API_CONTRACTS.md#get-owner-me
  """
  use MyoningApiWeb, :controller

  alias MyoningApi.Owner

  def me(conn, _params) do
    %{owner: owner, stores: stores} = Owner.me_dashboard(conn.assigns.current_owner)

    json(conn, %{
      owner: %{
        id: owner.id,
        phone_e164: owner.phone_e164,
        display_name: owner.display_name
      },
      stores:
        Enum.map(stores, fn s ->
          MyoningApiWeb.StoreJSON.show(%{store: s}).data
          |> Map.put(:product_count, s.product_count)
        end)
    })
  end
end
