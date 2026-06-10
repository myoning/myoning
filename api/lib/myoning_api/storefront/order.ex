defmodule MyoningApi.Storefront.Order do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  # Lifecycle order. `awaiting_payment` sits between confirmed and ready (the
  # owner is waiting for the buyer to pay — myoning never holds the money).
  # `cancelled` is an exception reachable from any state.
  @statuses ~w(pending confirmed awaiting_payment ready delivered cancelled)

  # The normal forward path; cancelled is handled separately.
  @flow ~w(pending confirmed awaiting_payment ready delivered)

  schema "orders" do
    field :cart_token, :string
    field :status, :string, default: "pending"
    field :subtotal, :integer, default: 0
    # Fingerprint of the normalized line items; the anti-double-tap window
    # matches on it so different carts with equal totals are never merged.
    field :items_hash, :string
    field :note, :string
    field :customer_name, :string
    field :placed_at, :utc_datetime

    belongs_to :store, MyoningApi.Storefront.Store
    has_many :items, MyoningApi.Storefront.OrderItem, preload_order: [asc: :position]

    timestamps(type: :utc_datetime)
  end

  @doc "All allowed statuses, in lifecycle order."
  def statuses, do: @statuses

  @doc """
  True when changing from `from` to `to` is an *unusual* move worth confirming:
  going backwards in the flow, cancelling something already ready/delivered, or
  touching an order that's already delivered or cancelled. Forward steps and
  cancelling an early order are normal (no prompt).
  """
  def weird_transition?(from, to) do
    cond do
      from == to -> false
      from == "cancelled" -> true
      from == "delivered" -> true
      to == "cancelled" -> from in ~w(ready delivered)
      true -> backwards?(from, to)
    end
  end

  defp backwards?(from, to) do
    fi = Enum.find_index(@flow, &(&1 == from))
    ti = Enum.find_index(@flow, &(&1 == to))
    is_integer(fi) and is_integer(ti) and ti < fi
  end

  def changeset(order, attrs) do
    order
    |> cast(attrs, [:store_id, :cart_token, :status, :subtotal, :items_hash, :note, :customer_name, :placed_at])
    |> validate_required([:store_id, :subtotal, :placed_at])
    |> validate_inclusion(:status, @statuses)
    |> validate_number(:subtotal, greater_than_or_equal_to: 0)
    |> cast_assoc(:items, with: &MyoningApi.Storefront.OrderItem.changeset/2)
    |> assoc_constraint(:store)
  end

  @doc "Owner-side status update only."
  def status_changeset(order, attrs) do
    order
    |> cast(attrs, [:status])
    |> validate_required([:status])
    |> validate_inclusion(:status, @statuses)
  end
end
