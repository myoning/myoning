defmodule MyoningApi.Repo.Migrations.AddImageToStores do
  use Ecto.Migration

  def change do
    alter table(:stores) do
      add :image_url, :string
    end
  end
end
