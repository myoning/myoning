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
    # The buyer's per-device cart token; the anti-abuse key (one review per
    # token per store). Nil for seed/decoration reviews.
    field :cart_token, :string

    belongs_to :store, MyoningApi.Storefront.Store

    timestamps(type: :utc_datetime)
  end

  @required ~w(store_id author_name author_initials rating text placed_at)a
  @optional ~w(product_name reply cart_token)a

  @doc """
  Trusted/internal changeset (seeds, scenarios, the owner reply path). Casts
  every field including the server-only ones; the caller is responsible for
  the values.
  """
  def changeset(review, attrs) do
    review
    |> cast(attrs, @required ++ @optional)
    |> validate_required(@required)
    |> validate_inclusion(:rating, 1..5)
    |> assoc_constraint(:store)
  end

  @doc """
  Buyer-submitted review. Casts ONLY the three fields the buyer controls
  (`author_name`, `rating`, `text`) — never `store_id`, `author_initials`,
  `placed_at` or `cart_token`, which the context derives server-side (see
  `MyoningApi.Storefront.create_review/3`). Validates the rating range and
  sane lengths so the form surfaces friendly errors.
  """
  def public_changeset(review, attrs) do
    review
    |> cast(attrs, ~w(author_name rating text)a)
    |> validate_required(~w(author_name rating text)a)
    |> validate_inclusion(:rating, 1..5)
    |> validate_length(:author_name, min: 2, max: 60)
    |> validate_length(:text, min: 3, max: 500)
  end

  @doc """
  Derive author initials from a name: the first letter of the first two
  words, upcased (\"María José Pérez\" → \"MJ\", \"Juan\" → \"J\").
  """
  def initials(name) when is_binary(name) do
    name
    |> String.split(~r/\s+/, trim: true)
    |> Enum.take(2)
    |> Enum.map_join("", fn word -> word |> String.first() |> String.upcase() end)
  end

  def initials(_), do: ""
end
