defmodule MyoningApi.Repo.Migrations.AddCartTokenToReviews do
  use Ecto.Migration

  # The buyer's per-device cart token authoring a review. Used as the
  # anti-abuse key: one review per token per store. Nullable because the
  # seed/decoration reviews predate it (and stay token-less).
  def change do
    alter table(:reviews) do
      add :cart_token, :string
    end

    create index(:reviews, [:store_id, :cart_token])
  end
end
