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

  def changeset(store, attrs) do
    store
    |> cast(attrs, @required ++ @optional)
    |> validate_required(@required)
    |> validate_format(:slug, ~r/^[a-z0-9][a-z0-9-]*[a-z0-9]?$/,
      message: "must be lowercase letters, digits, hyphens")
    |> validate_length(:slug, min: 2, max: 64)
    |> unique_constraint(:slug)
  end
end
