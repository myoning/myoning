defmodule MyoningApi.Storefront.Store do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  schema "stores" do
    field :slug, :string
    field :name, :string
    field :emoji, :string, default: "🏪"
    field :description, :string
    field :city, :string
    field :building, :string
    field :whatsapp_phone, :string
    field :rating, :decimal, default: Decimal.new(0)
    field :review_count, :integer, default: 0
    field :sales_count, :integer, default: 0
    field :years_active, :integer, default: 0
    field :bg_color, :string, default: "#F5E1C8"
    field :is_paused, :boolean, default: false
    field :leads_used, :integer, default: 0
    field :leads_cap, :integer, default: 1000
    field :opening_days, {:array, :string}, default: []
    field :pickup_hours, :string
    field :policy, :string
    field :bio, :string

    belongs_to :owner, MyoningApi.Auth.Owner

    has_many :products, MyoningApi.Storefront.Product
    has_many :reviews, MyoningApi.Storefront.Review

    timestamps(type: :utc_datetime)
  end

  @required ~w(slug name)a
  @optional ~w(emoji description city building whatsapp_phone rating review_count
               sales_count years_active bg_color is_paused leads_used leads_cap
               opening_days pickup_hours policy bio owner_id)a

  # Fields an authenticated owner is allowed to set on their own store. This is
  # deliberately a strict subset of @optional: trust/plan fields (rating,
  # review_count, sales_count, years_active, leads_used, leads_cap, is_paused)
  # are excluded so an owner can't fake their reputation or lift their own plan
  # limits. `owner_id` is also excluded — it's assigned server-side from the
  # session (see `MyoningApi.Owner.create_store/2`), never from client input,
  # so an owner can neither claim someone else's store nor give theirs away.
  @owner_editable ~w(slug name emoji description city building whatsapp_phone
                     opening_days pickup_hours policy bio)a

  def changeset(store, attrs) do
    store
    |> cast(attrs, @required ++ @optional)
    |> validate()
  end

  @doc """
  Changeset for the authenticated-owner write path (create/update via the
  owner API). Casts only owner-editable fields — never the trust/plan columns.
  Internal callers (seeds, `Showcase`, `Scenarios`) keep using `changeset/2`.
  """
  def owner_changeset(store, attrs) do
    store
    |> cast(attrs, @owner_editable)
    |> validate()
  end

  defp validate(changeset) do
    changeset
    |> validate_required(@required)
    |> validate_format(:slug, ~r/^[a-z0-9][a-z0-9-]*[a-z0-9]?$/,
      message: "must be lowercase letters, digits, hyphens")
    |> validate_length(:slug, min: 2, max: 64)
    |> unique_constraint(:slug)
  end
end
