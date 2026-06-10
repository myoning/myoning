defmodule MyoningApi.Sim.Builder do
  @moduledoc """
  Turns a normalized universe (from `MyoningApi.Sim.Loader`) into real DB rows,
  using the exact write paths the UI uses.

  For each NEW store:

    * an owner row (`Auth.Owner` changeset + Repo) — phone `+5698` plus 7 unique
      digits, `display_name` derived from the store name;
    * the store via `Owner.create_store/2` (string-keyed public attrs);
    * trust/display fields the public changeset deliberately won't take
      (`years_active`, `sales_count`) via the internal `Store.changeset/2` —
      `rating`/`review_count` stay 0 here, because reviews recompute them for
      real later;
    * the tier via `Owner.set_tier/2` when not silver (so variant params persist
      and product limits lift);
    * products via `Owner.create_product/2`, including nested `"variants"` /
      `"pickup_slots"` params for the tiers where they persist.

  "Existing" stores are looked up by slug and left untouched here — only the day
  loop attaches activity to them.

  Returns a list of `built_store` maps the day loop drives:

      %{
        store_id: id,            # current DB id
        slug: slug,              # current slug (NEW or existing)
        category: category,      # for review-bank matching + buyer affinity
        activity_weight: float,
        reply_rate: float,
        pain: pain | nil,
        new_slug: slug | nil,    # for slug_moved
        existing: boolean,
        owner_id: id | nil       # nil for existing stores (not ours to know)
      }
  """

  alias MyoningApi.{Owner, Plans, Repo}
  alias MyoningApi.Auth.Owner, as: OwnerSchema
  alias MyoningApi.Storefront.Store

  @doc "Build every store in the universe. Returns {built_stores, warnings}."
  def build(stores, taken_phone_digits \\ MapSet.new()) do
    {built, _phones, warnings} =
      Enum.reduce(stores, {[], taken_phone_digits, []}, fn store, {acc, phones, warns} ->
        case build_store(store, phones) do
          {:ok, built, phones} -> {acc ++ [built], phones, warns}
          {:skip, msg} -> {acc, phones, warns ++ [msg]}
        end
      end)

    {built, warnings}
  end

  defp build_store(%{existing: true} = store, phones) do
    case MyoningApi.Storefront.get_store_by_slug(store.slug) do
      nil ->
        {:skip, "existing store #{inspect(store.slug)} not found in DB; skipped"}

      %Store{} = row ->
        # An existing store can carry a tier_change ("this demo store upgraded
        # at some point") — apply it via the real set_tier path. Everything else
        # about the store is left untouched; only activity gets attached later.
        row = apply_existing_tier_change(row, store)
        {:ok, to_built(row, store, nil), phones}
    end
  end

  defp build_store(store, phones) do
    {phone, digits, phones} = unique_phone(phones)

    with {:ok, owner} <- create_owner(phone, store.name),
         {:ok, row} <- create_store(owner, store),
         {:ok, row} <- apply_trust_fields(row, store),
         {:ok, row} <- maybe_set_tier(row, store) do
      create_products(row, store)
      built = to_built(Repo.reload!(row), store, owner.id)
      {:ok, built, phones}
    else
      {:error, reason} ->
        # A bad store entry must not abort the whole build; note + skip. Free the
        # phone digits back so the next store can reuse them.
        {:skip, "store #{inspect(store.slug)} build failed: #{inspect(reason)} (digits #{digits})"}
    end
  end

  defp apply_existing_tier_change(%Store{} = row, %{tier_change: tier})
       when tier in ["silver", "gold", "diamond"] do
    case Owner.set_tier(row, tier) do
      {:ok, updated} -> updated
      _ -> row
    end
  end

  defp apply_existing_tier_change(%Store{} = row, _store), do: row

  defp create_owner(phone, store_name) do
    %OwnerSchema{}
    |> OwnerSchema.changeset(%{phone_e164: phone, display_name: display_name(store_name)})
    |> Repo.insert()
  end

  # Public create path (string keys, exactly like the onboarding form).
  defp create_store(owner, store) do
    attrs =
      %{
        "slug" => store.slug,
        "name" => store.name,
        "emoji" => store.emoji,
        "description" => store.description,
        "city" => store.city,
        "building" => store.building,
        "category" => store.category,
        "tags" => store.tags,
        "opening_days" => store.opening_days,
        "pickup_hours" => store.pickup_hours,
        "policy" => store.policy,
        "bio" => store.bio,
        "image_url" => store.image_url
      }
      |> drop_nil_values()

    Owner.create_store(owner, attrs)
  end

  # Trust/display fields the public changeset won't accept. Set via the internal
  # changeset/2 — but NEVER rating/review_count (reviews recompute those).
  defp apply_trust_fields(%Store{} = row, store) do
    years = store.years_active || Enum.random(0..6)
    # sales_count ≈ activity_weight × 37 ± a little jitter, floored at 0.
    base = round(store.activity_weight * 37)
    sales = max(0, base + Enum.random(-6..6))

    row
    |> Store.changeset(%{"years_active" => years, "sales_count" => sales})
    |> Repo.update()
  end

  defp maybe_set_tier(%Store{} = row, %{tier: "silver"}), do: {:ok, row}

  defp maybe_set_tier(%Store{} = row, %{tier: tier}) do
    Owner.set_tier(row, tier)
  end

  # Insert products via the real owner path. Variants/pickup slots are passed as
  # nested params; Owner.create_product gates them by tier (stripped on silver),
  # so we only bother attaching them when the tier persists them.
  defp create_products(%Store{} = row, store) do
    persist_variants? = Plans.variants?(row.tier)

    Enum.each(store.products, fn product ->
      attrs = product_attrs(product, persist_variants?)
      Owner.create_product(row, attrs)
    end)
  end

  defp product_attrs(product, persist_variants?) do
    base =
      %{
        "name" => product.name,
        "price" => product.price,
        "stock" => product.stock,
        "status" => product.status,
        "description" => product.description,
        "image_url" => product.image_url
      }
      |> drop_nil_values()

    if persist_variants? do
      base
      |> maybe_put_variants(product.variants)
      |> maybe_put_slots(product.pickup_slots)
    else
      base
    end
  end

  defp maybe_put_variants(attrs, []), do: attrs

  defp maybe_put_variants(attrs, variants) do
    # cast_assoc reads an indexed map (the LiveView form shape), not a list.
    params =
      variants
      |> Enum.with_index()
      |> Map.new(fn {v, i} ->
        {Integer.to_string(i),
         %{
           "name" => v.name,
           "price_delta" => v.price_delta,
           "in_stock" => v.in_stock,
           "position" => i
         }}
      end)

    Map.put(attrs, "variants", params)
  end

  defp maybe_put_slots(attrs, []), do: attrs

  defp maybe_put_slots(attrs, slots) do
    params =
      slots
      |> Enum.with_index()
      |> Map.new(fn {s, i} ->
        {Integer.to_string(i),
         %{
           "day_label" => s.day_label,
           "hours" => s.hours,
           "available" => s.available,
           "position" => i
         }}
      end)

    Map.put(attrs, "pickup_slots", params)
  end

  defp to_built(%Store{} = row, store, owner_id) do
    %{
      store_id: row.id,
      slug: row.slug,
      category: row.category || store.category,
      activity_weight: store.activity_weight,
      reply_rate: store.reply_rate,
      pain: store.pain,
      new_slug: store.new_slug,
      existing: store.existing,
      tier_change: Map.get(store, :tier_change),
      owner_id: owner_id
    }
  end

  # ---- helpers ---------------------------------------------------------

  # Phone is "+5698" + 7 unique digits. We track the 7-digit suffix so re-runs
  # and multi-store builds never collide on the owners unique phone index.
  defp unique_phone(phones) do
    digits = next_free_digits(phones)
    {"+5698" <> digits, digits, MapSet.put(phones, digits)}
  end

  defp next_free_digits(phones) do
    digits = random_7_digits()
    if MapSet.member?(phones, digits), do: next_free_digits(phones), else: digits
  end

  defp random_7_digits do
    0..9_999_999
    |> Enum.random()
    |> Integer.to_string()
    |> String.pad_leading(7, "0")
  end

  # display_name from store name, trimmed to the owners column's comfort zone.
  defp display_name(store_name) do
    store_name |> String.slice(0, 60)
  end

  defp drop_nil_values(map) do
    map
    |> Enum.reject(fn {_k, v} -> is_nil(v) end)
    |> Map.new()
  end
end
