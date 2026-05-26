defmodule MyoningApi.Repo.Migrations.AddTierToStores do
  use Ecto.Migration

  def change do
    alter table(:stores) do
      add :tier, :string, null: false, default: "silver"
    end
  end
end
