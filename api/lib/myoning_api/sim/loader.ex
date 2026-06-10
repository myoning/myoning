defmodule MyoningApi.Sim.Loader do
  @moduledoc """
  Reads the JSON "universe" the simulator replays activity against.

  The universe is a directory (default `priv/sim`) of plain JSON written by
  separate authoring agents. This loader is deliberately TOLERANT: files may be
  missing, keys may be absent, and lists may carry duplicates. Nothing here
  touches the database — it only parses + normalizes into plain maps the
  builder/day-loop consume, with every field defaulted so a sparse universe
  still runs.

  Files (all optional):

    * `stores_1.json`, `stores_2.json`, ... — every `stores_*.json` is read and
      its stores concatenated. A store may be flagged `"existing": true`
      (already seeded — look up by slug, only attach activity) or be a NEW store
      the builder creates from scratch.
    * `buyers.json` — the neighbors who place orders / leave reviews.
    * `review_bank.json` — a pool of review texts keyed by store category.

  Each file may be either a bare JSON array or an object wrapping the array
  under a conventional key (`"stores"`, `"buyers"`, `"reviews"`), so the loader
  accepts whatever shape the authoring agents emit.
  """

  @doc """
  Load + normalize the whole universe from `dir`.

  Returns `%{stores: [...], buyers: [...], review_bank: [...], warnings: [...]}`.
  `warnings` is a human-readable list of tolerated oddities (missing files,
  dropped duplicate slugs, entries skipped for missing required keys) so the
  task can surface them without failing.
  """
  def load(dir) do
    {store_files, file_warnings} = read_store_files(dir)

    # Each store file may carry NEW stores (under "stores") and a separate list
    # of EXISTING (already-seeded) stores to only attach activity to (under
    # "existing"). We normalize both and concatenate; an existing entry just
    # carries `existing: true` so the builder looks it up instead of creating it.
    raw_new = Enum.flat_map(store_files, fn {_path, new, _existing} -> new end)
    raw_existing = Enum.flat_map(store_files, fn {_path, _new, existing} -> existing end)

    {new_stores, new_warnings} = normalize_stores(raw_new)
    {existing_stores, existing_warnings} = normalize_existing_stores(raw_existing)

    {buyers, buyer_warnings} = load_buyers(dir)
    {bank, bank_warnings} = load_review_bank(dir)

    %{
      stores: new_stores ++ existing_stores,
      buyers: buyers,
      review_bank: bank,
      warnings:
        file_warnings ++ new_warnings ++ existing_warnings ++ buyer_warnings ++ bank_warnings
    }
  end

  @doc """
  Normalize an already-decoded universe (the test path: an inline map of lists,
  string- or atom-keyed). Same return shape as `load/1`. Keeps the test from
  needing JSON files on disk.
  """
  def normalize(%{} = universe) do
    raw_stores = fetch_list(universe, ["stores", :stores])
    raw_existing = fetch_list(universe, ["existing", :existing])
    raw_buyers = fetch_list(universe, ["buyers", :buyers])
    raw_bank = fetch_list(universe, ["reviews", :reviews, "review_bank", :review_bank])

    {stores, sw} = normalize_stores(raw_stores)
    {existing, ew} = normalize_existing_stores(raw_existing)
    {buyers, bw} = normalize_buyers(raw_buyers)
    {bank, kw} = normalize_review_bank(raw_bank)

    %{stores: stores ++ existing, buyers: buyers, review_bank: bank, warnings: sw ++ ew ++ bw ++ kw}
  end

  # ---- store files -----------------------------------------------------

  defp read_store_files(dir) do
    paths = dir |> Path.join("stores_*.json") |> Path.wildcard() |> Enum.sort()

    if paths == [] do
      {[], ["no stores_*.json found in #{dir}"]}
    else
      Enum.reduce(paths, {[], []}, fn path, {files, warns} ->
        case read_json_object(path) do
          {:ok, %{} = obj} ->
            new = fetch_list(obj, ["stores", :stores])
            existing = fetch_list(obj, ["existing", :existing])
            {files ++ [{path, new, existing}], warns}

          {:ok, list} when is_list(list) ->
            # Bare array: treat the whole file as new stores, no existing list.
            {files ++ [{path, list, []}], warns}

          {:error, msg} ->
            {files, warns ++ [msg]}
        end
      end)
    end
  end

  defp normalize_stores(raw) do
    {stores, _seen, warnings} =
      Enum.reduce(raw, {[], MapSet.new(), []}, fn entry, {acc, seen, warns} ->
        case normalize_store(entry) do
          {:ok, store} ->
            if MapSet.member?(seen, store.slug) do
              # Duplicate slug across files: keep the first, drop the rest — the
              # builder would otherwise collide on the unique slug index.
              {acc, seen, warns ++ ["duplicate store slug #{inspect(store.slug)} dropped"]}
            else
              {acc ++ [store], MapSet.put(seen, store.slug), warns}
            end

          {:error, msg} ->
            {acc, seen, warns ++ [msg]}
        end
      end)

    {stores, warnings}
  end

  defp normalize_store(entry) when is_map(entry) do
    slug = sget(entry, "slug")
    name = sget(entry, "name")

    cond do
      not is_binary(slug) or slug == "" ->
        {:error, "store entry missing slug: #{inspect(Map.keys(entry))}"}

      not is_binary(name) or name == "" ->
        {:error, "store #{inspect(slug)} missing name"}

      true ->
        {:ok,
         %{
           slug: slug,
           name: name,
           # Owner-editable / public store fields (string keys for create_store).
           emoji: sget(entry, "emoji"),
           description: sget(entry, "description"),
           city: sget(entry, "city"),
           building: sget(entry, "building"),
           category: sget(entry, "category"),
           tags: as_string_list(sget(entry, "tags")),
           opening_days: as_string_list(sget(entry, "opening_days")),
           pickup_hours: sget(entry, "pickup_hours"),
           policy: sget(entry, "policy"),
           bio: sget(entry, "bio"),
           image_url: sget(entry, "image_url"),
           # Trust / plan / sim-control fields.
           tier: normalize_tier(sget(entry, "tier")),
           tier_change: normalize_tier_change(sget(entry, "tier_change")),
           existing: sget(entry, "existing") == true,
           activity_weight: as_number(sget(entry, "activity_weight"), 1.0),
           years_active: as_int(sget(entry, "years_active"), nil),
           reply_rate: as_number(sget(entry, "reply_rate"), 0.5),
           pain: normalize_pain(sget(entry, "pain")),
           new_slug: sget(entry, "new_slug"),
           products: normalize_products(sget(entry, "products"))
         }}
    end
  end

  defp normalize_store(other), do: {:error, "store entry not an object: #{inspect(other)}"}

  # ---- existing (already-seeded) stores --------------------------------

  # The separate "existing" list carries only sim-control fields (slug + pain +
  # weights + optional tier_change) for demo stores that already live in the DB.
  # Builder looks them up by slug and only attaches activity — never recreates.
  defp normalize_existing_stores(raw) do
    {stores, _seen, warnings} =
      Enum.reduce(raw, {[], MapSet.new(), []}, fn entry, {acc, seen, warns} ->
        case normalize_existing(entry) do
          {:ok, store} ->
            if MapSet.member?(seen, store.slug) do
              {acc, seen, warns ++ ["duplicate existing slug #{inspect(store.slug)} dropped"]}
            else
              {acc ++ [store], MapSet.put(seen, store.slug), warns}
            end

          {:error, msg} ->
            {acc, seen, warns ++ [msg]}
        end
      end)

    {stores, warnings}
  end

  defp normalize_existing(entry) when is_map(entry) do
    slug = sget(entry, "slug")

    if is_binary(slug) and slug != "" do
      {:ok,
       %{
         slug: slug,
         # Name is unknown/irrelevant for an existing store (we look it up); keep
         # the same shape as a normalized new store so the builder/day-loop are
         # uniform. Public/product fields are empty — nothing is created.
         name: sget(entry, "name") || slug,
         emoji: nil,
         description: nil,
         city: nil,
         building: nil,
         category: sget(entry, "category"),
         tags: [],
         opening_days: [],
         pickup_hours: nil,
         policy: nil,
         bio: nil,
         image_url: nil,
         tier: normalize_tier(sget(entry, "tier")),
         tier_change: normalize_tier_change(sget(entry, "tier_change")),
         existing: true,
         activity_weight: as_number(sget(entry, "activity_weight"), 1.0),
         years_active: nil,
         reply_rate: as_number(sget(entry, "reply_rate"), 0.5),
         pain: normalize_pain(sget(entry, "pain")),
         new_slug: sget(entry, "new_slug"),
         products: []
       }}
    else
      {:error, "existing store entry missing slug: #{inspect(entry)}"}
    end
  end

  defp normalize_existing(other), do: {:error, "existing entry not an object: #{inspect(other)}"}

  defp normalize_products(nil), do: []
  defp normalize_products(list) when is_list(list), do: Enum.flat_map(list, &normalize_product/1)
  defp normalize_products(_), do: []

  defp normalize_product(entry) when is_map(entry) do
    name = sget(entry, "name")
    price = as_int(sget(entry, "price"), nil)

    if is_binary(name) and name != "" and is_integer(price) do
      [
        %{
          name: name,
          price: price,
          stock: as_int(sget(entry, "stock"), 0),
          status: sget(entry, "status") || "available",
          description: sget(entry, "description"),
          image_url: sget(entry, "image_url"),
          variants: normalize_variants(sget(entry, "variants")),
          pickup_slots: normalize_slots(sget(entry, "pickup_slots"))
        }
      ]
    else
      # Skip malformed product rather than fail the whole load.
      []
    end
  end

  defp normalize_product(_), do: []

  defp normalize_variants(nil), do: []

  defp normalize_variants(list) when is_list(list) do
    Enum.flat_map(list, fn v ->
      name = sget(v, "name")

      if is_binary(name) and name != "" do
        [
          %{
            name: name,
            price_delta: as_int(sget(v, "price_delta"), 0),
            in_stock: sget(v, "in_stock") != false
          }
        ]
      else
        []
      end
    end)
  end

  defp normalize_variants(_), do: []

  defp normalize_slots(nil), do: []

  defp normalize_slots(list) when is_list(list) do
    Enum.flat_map(list, fn s ->
      day = sget(s, "day_label")
      hours = sget(s, "hours")

      if is_binary(day) and day != "" and is_binary(hours) and hours != "" do
        [%{day_label: day, hours: hours, available: sget(s, "available") != false}]
      else
        []
      end
    end)
  end

  defp normalize_slots(_), do: []

  # ---- buyers ----------------------------------------------------------

  defp load_buyers(dir) do
    path = Path.join(dir, "buyers.json")

    case read_json_list(path, ["buyers", :buyers]) do
      {:ok, list} -> normalize_buyers(list)
      {:error, msg} -> {[], [msg]}
    end
  end

  defp normalize_buyers(raw) do
    {buyers, _seen, warnings} =
      raw
      |> Enum.with_index()
      |> Enum.reduce({[], MapSet.new(), []}, fn {entry, idx}, {acc, seen, warns} ->
        case normalize_buyer(entry, idx) do
          {:ok, buyer} ->
            if MapSet.member?(seen, buyer.id) do
              {acc, seen, warns ++ ["duplicate buyer id #{inspect(buyer.id)} dropped"]}
            else
              {acc ++ [buyer], MapSet.put(seen, buyer.id), warns}
            end

          {:error, msg} ->
            {acc, seen, warns ++ [msg]}
        end
      end)

    {buyers, warnings}
  end

  defp normalize_buyer(entry, idx) when is_map(entry) do
    name = sget(entry, "name")

    if is_binary(name) and name != "" do
      # A stable id is the review-dedup key (token = "sim-buyer-<id>"); fall back
      # to the positional index so a bank without explicit ids still works.
      id = entry |> sget("id") |> to_string_or(idx)

      {:ok,
       %{
         id: id,
         name: name,
         frequency_weight: as_number(sget(entry, "frequency_weight"), 1.0),
         favorite_categories: as_string_list(sget(entry, "favorite_categories")),
         review_probability: as_number(sget(entry, "review_probability"), 0.4)
       }}
    else
      {:error, "buyer entry missing name: #{inspect(entry)}"}
    end
  end

  defp normalize_buyer(other, _idx), do: {:error, "buyer entry not an object: #{inspect(other)}"}

  # ---- review bank -----------------------------------------------------

  defp load_review_bank(dir) do
    path = Path.join(dir, "review_bank.json")

    case read_json_list(path, ["reviews", :reviews]) do
      {:ok, list} -> normalize_review_bank(list)
      {:error, msg} -> {[], [msg]}
    end
  end

  defp normalize_review_bank(raw) do
    {bank, warnings} =
      Enum.reduce(raw, {[], []}, fn entry, {acc, warns} ->
        case normalize_bank_entry(entry) do
          {:ok, e} -> {acc ++ [e], warns}
          {:error, msg} -> {acc, warns ++ [msg]}
        end
      end)

    {bank, warnings}
  end

  defp normalize_bank_entry(entry) when is_map(entry) do
    text = sget(entry, "text")
    rating = as_int(sget(entry, "rating"), nil)

    cond do
      not is_binary(text) or text == "" ->
        {:error, "review bank entry missing text"}

      rating not in 1..5 ->
        {:error, "review bank entry has invalid rating: #{inspect(rating)}"}

      true ->
        {:ok, %{category: sget(entry, "category"), rating: rating, text: text}}
    end
  end

  defp normalize_bank_entry(other), do: {:error, "review bank entry not an object: #{inspect(other)}"}

  # ---- json + coercion helpers -----------------------------------------

  # Read a JSON file that is either a bare array or an object wrapping the array
  # under one of `keys`. Missing file -> warning, not a crash.
  defp read_json_list(path, keys) do
    case File.read(path) do
      {:error, :enoent} ->
        {:error, "file not found: #{path}"}

      {:error, reason} ->
        {:error, "could not read #{path}: #{inspect(reason)}"}

      {:ok, body} ->
        case Jason.decode(body) do
          {:ok, list} when is_list(list) -> {:ok, list}
          {:ok, %{} = obj} -> {:ok, fetch_list(obj, keys)}
          {:ok, _other} -> {:error, "#{path}: expected array or object"}
          {:error, err} -> {:error, "#{path}: invalid JSON (#{Exception.message(err)})"}
        end
    end
  end

  # Read a JSON file and return the decoded value as-is (object or array), so the
  # caller can pull multiple keys (e.g. both "stores" and "existing"). Missing
  # file -> warning, not a crash.
  defp read_json_object(path) do
    case File.read(path) do
      {:error, :enoent} ->
        {:error, "file not found: #{path}"}

      {:error, reason} ->
        {:error, "could not read #{path}: #{inspect(reason)}"}

      {:ok, body} ->
        case Jason.decode(body) do
          {:ok, decoded} -> {:ok, decoded}
          {:error, err} -> {:error, "#{path}: invalid JSON (#{Exception.message(err)})"}
        end
    end
  end

  # First list found under any of `keys`, else [].
  defp fetch_list(map, keys) do
    Enum.find_value(keys, [], fn k ->
      case Map.get(map, k) do
        list when is_list(list) -> list
        _ -> nil
      end
    end)
  end

  # String-keyed get that also tolerates an atom key (inline test universe).
  defp sget(map, key) when is_map(map) do
    case Map.get(map, key) do
      nil -> Map.get(map, safe_atom(key))
      val -> val
    end
  end

  defp safe_atom(key) when is_binary(key) do
    String.to_existing_atom(key)
  rescue
    ArgumentError -> :__sim_missing__
  end

  defp normalize_tier(tier) when tier in ["silver", "gold", "diamond"], do: tier
  defp normalize_tier(_), do: "silver"

  # tier_change: a target tier to switch an existing store to mid-sim (via
  # set_tier), or nil/"none" for no change.
  defp normalize_tier_change(tier) when tier in ["silver", "gold", "diamond"], do: tier
  defp normalize_tier_change(_), do: nil

  # Known pains the day-loop branches on; anything else -> nil (plain store).
  @pains ~w(product_limit_upgrade product_limit_stuck leads_exhausted inventory_only
            paused_vacation slug_moved new_empty)
  defp normalize_pain(p) when is_binary(p) do
    if p in @pains, do: p, else: nil
  end

  defp normalize_pain(_), do: nil

  defp as_string_list(nil), do: []
  defp as_string_list(list) when is_list(list), do: Enum.filter(list, &is_binary/1)
  defp as_string_list(_), do: []

  defp as_number(n, _default) when is_number(n), do: n
  defp as_number(_, default), do: default

  defp as_int(n, _default) when is_integer(n), do: n
  defp as_int(n, _default) when is_float(n), do: trunc(n)
  defp as_int(_, default), do: default

  defp to_string_or(nil, fallback), do: to_string(fallback)
  defp to_string_or(val, _fallback) when is_binary(val), do: val
  defp to_string_or(val, _fallback), do: to_string(val)
end
