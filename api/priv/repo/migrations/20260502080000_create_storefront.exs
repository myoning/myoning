defmodule MyoningApi.Repo.Migrations.CreateStorefront do
  use Ecto.Migration

  def change do
    create table(:stores, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :slug, :string, null: false
      add :name, :string, null: false
      add :emoji, :string, default: "🏪"
      add :description, :text
      add :city, :string
      add :building, :string
      add :whatsapp_phone, :string
      add :rating, :decimal, precision: 3, scale: 2, default: 0
      add :review_count, :integer, default: 0
      add :sales_count, :integer, default: 0
      add :years_active, :integer, default: 0
      add :bg_color, :string, default: "#F5E1C8"
      add :is_paused, :boolean, null: false, default: false
      add :leads_used, :integer, default: 0
      add :leads_cap, :integer, default: 1000
      add :opening_days, {:array, :string}, default: []
      add :pickup_hours, :string
      add :policy, :text
      add :bio, :text
      timestamps(type: :utc_datetime)
    end

    create unique_index(:stores, [:slug])

    create table(:products, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :store_id, references(:stores, type: :binary_id, on_delete: :delete_all), null: false
      add :name, :string, null: false
      add :description, :text
      add :price, :integer, null: false
      add :stock, :integer, default: 0
      add :status, :string, null: false, default: "available"
      add :image_url, :string
      add :gradient, {:array, :string}, default: []
      add :position, :integer, default: 0
      add :visible, :boolean, null: false, default: true
      timestamps(type: :utc_datetime)
    end

    create index(:products, [:store_id, :position])
    create index(:products, [:store_id, :visible])

    create table(:product_variants, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :product_id, references(:products, type: :binary_id, on_delete: :delete_all), null: false
      add :name, :string, null: false
      add :price_delta, :integer, default: 0
      add :is_default, :boolean, null: false, default: false
      add :in_stock, :boolean, null: false, default: true
      add :position, :integer, default: 0
      timestamps(type: :utc_datetime)
    end

    create index(:product_variants, [:product_id, :position])

    create table(:product_pickup_slots, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :product_id, references(:products, type: :binary_id, on_delete: :delete_all), null: false
      add :day_label, :string, null: false
      add :hours, :string, null: false
      add :available, :boolean, null: false, default: true
      add :position, :integer, default: 0
      timestamps(type: :utc_datetime)
    end

    create index(:product_pickup_slots, [:product_id, :position])

    create table(:reviews, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :store_id, references(:stores, type: :binary_id, on_delete: :delete_all), null: false
      add :author_name, :string, null: false
      add :author_initials, :string, null: false
      add :rating, :integer, null: false
      add :text, :text, null: false
      add :placed_at, :utc_datetime, null: false
      add :product_name, :string
      add :reply, :text
      timestamps(type: :utc_datetime)
    end

    create index(:reviews, [:store_id, :placed_at])
  end
end
