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
    field :image_url, :string
    field :is_paused, :boolean, default: false
    field :leads_used, :integer, default: 0
    field :leads_cap, :integer, default: 1000
    # Monthly window ("YYYY-MM") leads_used belongs to; see MyoningApi.Plans.
    field :leads_period, :string
    field :tier, :string, default: "silver"
    field :opening_days, {:array, :string}, default: []
    field :pickup_hours, :string
    field :policy, :string
    field :bio, :string
    field :category, :string
    field :tags, {:array, :string}, default: []

    # Slug history for the "moving" (mudanza) flow: when a store renames, its
    # old slug stays reserved + redirecting until `former_slug_until`, then
    # frees. `slug_changed_at` gates adopting a brand-new (third) slug.
    field :former_slug, :string
    field :former_slug_until, :utc_datetime
    field :slug_changed_at, :utc_datetime

    belongs_to :owner, MyoningApi.Auth.Owner

    has_many :products, MyoningApi.Storefront.Product
    has_many :reviews, MyoningApi.Storefront.Review

    timestamps(type: :utc_datetime)
  end

  @required ~w(slug name)a
  @optional ~w(emoji description city building whatsapp_phone rating review_count
               sales_count years_active bg_color image_url is_paused leads_used leads_cap
               leads_period tier opening_days pickup_hours policy bio category tags owner_id
               former_slug former_slug_until slug_changed_at)a

  # Fields an authenticated owner is allowed to set on their own store. This is
  # deliberately a strict subset of @optional: trust/plan fields (rating,
  # review_count, sales_count, years_active, leads_used, leads_cap, is_paused)
  # are excluded so an owner can't fake their reputation or lift their own plan
  # limits. `owner_id` is also excluded — it's assigned server-side from the
  # session (see `MyoningApi.Owner.create_store/2`), never from client input,
  # so an owner can neither claim someone else's store nor give theirs away.
  @owner_editable ~w(slug name emoji description city building whatsapp_phone image_url
                     opening_days pickup_hours policy bio category tags)a

  # Slugs that collide with app routes or are reserved for grouping pages
  # (e.g. /category/:slug). A store can't claim these, otherwise /<slug> would be
  # shadowed or ambiguous.
  @reserved_slugs ~w(stores store orders order cart category admin login logout session dev-login new products product metrics settings hello health api assets fonts images uploads dev live robots favicon p)

  # Starts AND ends alphanumeric (the optional group must close on [a-z0-9],
  # so a trailing hyphen like "ab-" can't slip through); single chars are cut
  # off by the 2..64 length check.
  @slug_format ~r/^[a-z0-9](?:[a-z0-9-]*[a-z0-9])?$/

  @doc "True if a slug is well-formed and not reserved (uniqueness checked separately)."
  def valid_slug?(slug) when is_binary(slug),
    do: String.length(slug) in 2..64 and Regex.match?(@slug_format, slug) and slug not in @reserved_slugs

  def valid_slug?(_), do: false

  @doc "The reserved-slug list (route words + grouping namespaces)."
  def reserved_slugs, do: @reserved_slugs

  @doc "True while the store's previous slug is still in its redirect window."
  def former_active?(%__MODULE__{former_slug: f, former_slug_until: u})
      when is_binary(f) and not is_nil(u),
      do: DateTime.compare(u, DateTime.utc_now()) == :gt

  def former_active?(_), do: false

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
    |> update_change(:whatsapp_phone, &MyoningApi.Phone.normalize/1)
    |> validate_required(@required)
    |> validate_format(:slug, @slug_format, message: "must be lowercase letters, digits, hyphens")
    |> validate_length(:slug, min: 2, max: 64)
    |> validate_exclusion(:slug, @reserved_slugs, message: "ese nombre está reservado")
    |> MyoningApi.Storefront.SafeStyle.validate_image_url(:image_url)
    |> unique_constraint(:slug)
  end
end
