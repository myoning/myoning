defmodule MyoningApi.Repo.Migrations.AddTaxonomyToStores do
  use Ecto.Migration

  def change do
    alter table(:stores) do
      # Powers the Vitrina category chips and the diet quick-filters
      # (Sin gluten / Vegana). Barrio grouping reuses the existing `city`.
      add :category, :string
      add :tags, {:array, :string}, default: [], null: false
    end
  end
end
