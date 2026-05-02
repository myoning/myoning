defmodule MyoningApi.Storefront.Review do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  schema "reviews" do
    field :author_name, :string
    field :author_initials, :string
    field :rating, :integer
    field :text, :string
    field :placed_at, :utc_datetime
    field :product_name, :string
    field :reply, :string

    belongs_to :store, MyoningApi.Storefront.Store

    timestamps(type: :utc_datetime)
  end

  @required ~w(store_id author_name author_initials rating text placed_at)a
  @optional ~w(product_name reply)a

  def changeset(review, attrs) do
    review
    |> cast(attrs, @required ++ @optional)
    |> validate_required(@required)
    |> validate_inclusion(:rating, 1..5)
    |> assoc_constraint(:store)
  end
end
