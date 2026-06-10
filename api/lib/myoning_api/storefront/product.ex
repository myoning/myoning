defmodule MyoningApi.Storefront.Product do
  use Ecto.Schema
  import Ecto.Changeset

  alias MyoningApi.Storefront.{ProductPickupSlot, ProductVariant}

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  @statuses ~w(available lowstock soldout oncommission hidden)

  schema "products" do
    field :name, :string
    field :description, :string
    field :price, :integer
    field :stock, :integer, default: 0
    field :status, :string, default: "available"
    field :image_url, :string
    field :gradient, {:array, :string}, default: []
    field :position, :integer, default: 0
    field :visible, :boolean, default: true

    belongs_to :store, MyoningApi.Storefront.Store

    has_many :variants, MyoningApi.Storefront.ProductVariant,
      preload_order: [asc: :position],
      on_replace: :delete

    has_many :pickup_slots, MyoningApi.Storefront.ProductPickupSlot,
      preload_order: [asc: :position],
      on_replace: :delete

    timestamps(type: :utc_datetime)
  end

  @required ~w(store_id name price)a
  @optional ~w(description stock status image_url gradient position visible)a

  def changeset(product, attrs) do
    product
    |> cast(attrs, @required ++ @optional)
    |> validate_required(@required)
    |> validate_inclusion(:status, @statuses)
    |> validate_number(:price, greater_than_or_equal_to: 0)
    |> validate_number(:stock, greater_than_or_equal_to: 0)
    |> MyoningApi.Storefront.SafeStyle.validate_image_url(:image_url)
    |> MyoningApi.Storefront.SafeStyle.validate_colors(:gradient)
    # cast_assoc only acts when its keys (or the sort/drop params) are present,
    # so flows that don't send "variants"/"pickup_slots" are untouched. The
    # owner editor sends them; the storefront/factory create flows don't.
    |> cast_assoc(:variants,
      with: &ProductVariant.nested_changeset/2,
      sort_param: :variants_sort,
      drop_param: :variants_drop
    )
    |> cast_assoc(:pickup_slots,
      with: &ProductPickupSlot.nested_changeset/2,
      sort_param: :pickup_slots_sort,
      drop_param: :pickup_slots_drop
    )
    |> reindex_positions(:variants)
    |> reindex_positions(:pickup_slots)
    |> assoc_constraint(:store)
  end

  # Re-number each surviving child's :position to its order in the list, so the
  # owner's drag-reorder (and post-drop compaction) is what determines display
  # order. Only runs when the assoc was actually cast (a change is present);
  # children flagged for deletion (:replace action) keep their place in the list
  # so Ecto still deletes them, but they don't consume a position index.
  #
  # We rewrite the child changesets in place under `changeset.changes[field]`
  # rather than re-running `put_change(parent, field, ...)`: feeding already-cast
  # child changesets back through `cast_assoc`/`put_assoc` is unsupported (Ecto
  # tracks each relation change exactly once).
  defp reindex_positions(changeset, field) do
    case Map.fetch(changeset.changes, field) do
      :error ->
        changeset

      {:ok, children} ->
        renumbered =
          children
          |> Enum.map_reduce(0, fn child, i ->
            if child.action == :replace do
              {child, i}
            else
              {put_change(child, :position, i), i + 1}
            end
          end)
          |> elem(0)

        %{changeset | changes: Map.put(changeset.changes, field, renumbered)}
    end
  end
end
