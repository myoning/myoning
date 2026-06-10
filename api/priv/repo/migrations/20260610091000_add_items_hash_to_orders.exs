defmodule MyoningApi.Repo.Migrations.AddItemsHashToOrders do
  use Ecto.Migration

  # Fingerprint of the order's normalized line items. The anti-double-tap
  # window matches on it (not just subtotal), so a *different* cart with the
  # same total is a real second order, never silently swallowed. Old rows stay
  # nil and simply never match new fingerprints.
  def change do
    alter table(:orders) do
      add :items_hash, :string
    end
  end
end
