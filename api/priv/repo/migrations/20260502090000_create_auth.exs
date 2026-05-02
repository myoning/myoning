defmodule MyoningApi.Repo.Migrations.CreateAuth do
  use Ecto.Migration

  def change do
    create table(:owners, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :phone_e164, :string, null: false
      add :display_name, :string
      add :last_login_at, :utc_datetime
      timestamps(type: :utc_datetime)
    end

    create unique_index(:owners, [:phone_e164])

    create table(:auth_otps, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :phone_e164, :string, null: false
      add :code_hash, :string, null: false
      add :expires_at, :utc_datetime, null: false
      add :consumed_at, :utc_datetime
      add :attempts, :integer, null: false, default: 0
      timestamps(type: :utc_datetime, updated_at: false)
    end

    create index(:auth_otps, [:phone_e164, :expires_at])

    # Link store to its owner. Old stores stay linked-less for now;
    # buyers don't care about owner_id, only the storefront read path.
    alter table(:stores) do
      add :owner_id, references(:owners, type: :binary_id, on_delete: :nilify_all)
    end

    create index(:stores, [:owner_id])
  end
end
