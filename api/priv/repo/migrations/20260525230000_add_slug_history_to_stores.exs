defmodule MyoningApi.Repo.Migrations.AddSlugHistoryToStores do
  use Ecto.Migration

  def change do
    alter table(:stores) do
      # When a store renames, its old slug stays reserved + redirecting until
      # `former_slug_until`, then frees for reuse. `slug_changed_at` gates how
      # soon a brand-new (third) slug can be adopted.
      add :former_slug, :string
      add :former_slug_until, :utc_datetime
      add :slug_changed_at, :utc_datetime
    end

    create index(:stores, [:former_slug])
  end
end
