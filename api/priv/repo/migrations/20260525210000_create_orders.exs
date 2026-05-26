defmodule MyoningApi.Repo.Migrations.CreateOrders do
  use Ecto.Migration

  def change do
    create table(:orders, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :store_id, references(:stores, type: :binary_id, on_delete: :delete_all), null: false
      # The buyer has no account; orders are tied to their per-device cart token
      # so they can see their own history ("Mis pedidos").
      add :cart_token, :string
      add :status, :string, null: false, default: "pending"
      add :subtotal, :integer, null: false, default: 0
      add :note, :text
      add :customer_name, :string
      add :placed_at, :utc_datetime, null: false
      timestamps(type: :utc_datetime)
    end

    create index(:orders, [:store_id, :placed_at])
    create index(:orders, [:cart_token, :store_id])

    # Snapshot of each line at order time (names/prices won't drift if the
    # owner later edits the catalog).
    create table(:order_items, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :order_id, references(:orders, type: :binary_id, on_delete: :delete_all), null: false
      add :name, :string, null: false
      add :variant_name, :string
      add :slot_label, :string
      add :qty, :integer, null: false, default: 1
      add :unit_price, :integer, null: false, default: 0
      add :line_total, :integer, null: false, default: 0
      add :position, :integer, default: 0
      timestamps(type: :utc_datetime)
    end

    create index(:order_items, [:order_id, :position])
  end
end
