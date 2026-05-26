defmodule MyoningApi.Storefront.OrderItem do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  schema "order_items" do
    field :name, :string
    field :variant_name, :string
    field :slot_label, :string
    field :qty, :integer, default: 1
    field :unit_price, :integer, default: 0
    field :line_total, :integer, default: 0
    field :position, :integer, default: 0

    belongs_to :order, MyoningApi.Storefront.Order

    timestamps(type: :utc_datetime)
  end

  def changeset(item, attrs) do
    item
    |> cast(attrs, [:name, :variant_name, :slot_label, :qty, :unit_price, :line_total, :position])
    |> validate_required([:name, :qty, :unit_price])
  end
end
