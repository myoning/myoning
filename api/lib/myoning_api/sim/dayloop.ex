defmodule MyoningApi.Sim.DayLoop do
  @moduledoc """
  Replays N days of realistic storefront activity against the REAL contexts
  (`Orders`, `Storefront`, `Owner`) — the same code paths the UI drives.

  The loop walks day 1..N (oldest first), and for each day:

    * places a target number of orders, distributed across stores by
      `activity_weight` and across buyers by `frequency_weight` +
      `favorite_categories` affinity;
    * BACKDATES every insert: `Orders.create_from_cart` stamps `placed_at = now`,
      so right after the insert we `Repo.update` the order to the simulated day
      (spread over the window up to yesterday, plausible hours 09:00–21:00).
      Same backdating for each review;
    * progresses earlier orders along the status flow
      (pending→confirmed→[awaiting_payment]→ready→delivered), cancels some early,
      and leaves the rest mid-flow;
    * after an order reaches `delivered`, sometimes leaves a review (bank entry
      matched to the store category) and the owner sometimes replies.

  Pains are handled per the simulation spec — see `run_pain_setup/2` and the
  per-store branches in `place_order_for/3`. Determinism comes from a single
  `:rand` seed set by the caller (the engine), so re-runs build the same world.

  All counters needed for the final summary are threaded through an accumulator
  map (`stats`) and returned.
  """

  alias MyoningApi.{Orders, Owner, Plans, Repo, Storefront}
  alias MyoningApi.Storefront.{Order, Product, Review, Store}

  @hour_min 9
  @hour_max 21

  @owner_replies [
    "¡Gracias por preferirnos!",
    "Mil gracias, te esperamos pronto.",
    "¡Qué alegría! Gracias por tu compra.",
    "Gracias por el cariño, un abrazo.",
    "¡Gracias! Cualquier cosa nos escribes."
  ]

  @notes [
    "Sin azúcar por favor",
    "Para las 18h si se puede",
    "Lo paso a buscar yo",
    "Que sea bien fresquito",
    "Gracias, sin apuro"
  ]

  @doc """
  Run the day loop.

    * `built_stores` — output of `MyoningApi.Sim.Builder.build/1`.
    * `buyers`, `review_bank` — normalized universe lists.
    * `opts` — `days:` (default 30) and `orders_per_day:` (default 34; injectable
      so tests can run a small, fast volume).

  Returns the populated `stats` map.
  """
  def run(built_stores, buyers, review_bank, opts \\ []) do
    days = Keyword.get(opts, :days, 30)
    per_day = Keyword.get(opts, :orders_per_day, 34)

    # Freeze a single "now" reference for the whole run. Every backdated
    # timestamp and every elapsed-day computation is relative to THIS instant.
    #
    # It defaults to the START OF TODAY (UTC midnight), NOT the current instant,
    # so two runs on the same day share an identical reference: order `placed_at`
    # values (and every stable hash derived from them — cancel/deliver/review
    # decisions) come out byte-for-byte identical, making the whole run
    # reproducible (trap 5). A live-instant reference would wobble by milliseconds
    # between runs and flip the occasional second-boundary, perturbing those
    # outcomes. Callers may inject `:now` for a fully fixed clock.
    base_now =
      case Keyword.get(opts, :now) do
        %DateTime{} = dt -> DateTime.truncate(dt, :second)
        nil -> beginning_of_today()
      end

    Process.put(:sim_base_now, base_now)

    stats = new_stats()

    # Per-store pre-day setup (e.g. leads_exhausted seeds a near-spent month).
    {built_stores, stats} =
      Enum.map_reduce(built_stores, stats, fn store, acc -> run_pain_setup(store, acc) end)

    # Day loop: thread BOTH the store list (pain-event flags like :_upgraded must
    # persist across days so an event fires once) and the stats accumulator.
    {stores, stats} =
      Enum.reduce(1..days, {built_stores, stats}, fn day, {stores, stats} ->
        run_day(day, days, stores, buyers, review_bank, per_day, stats)
      end)

    # Final settle: one extra progression pass ("the morning after") so orders
    # from the last day or two also advance toward delivered.
    stats = progress_open_orders(stores, days + 1, days, review_bank, buyers, stats)

    finalize(stats, stores)
  end

  # ---- per-day ---------------------------------------------------------

  # Returns {stores, stats} — stores may change via pain events.
  defp run_day(day, total_days, stores, buyers, bank, per_day, stats) do
    # 1) progress yesterday's-and-earlier orders along the flow.
    stats = progress_open_orders(stores, day, total_days, bank, buyers, stats)

    # 2) apply mid-sim pain events scheduled for this day (slug move, pause,
    #    upgrade adding products). Updated store flags carry forward.
    {stores, stats} = run_pain_events(stores, day, total_days, stats)

    # 3) place this day's orders.
    target = orders_target(per_day)

    Enum.reduce(1..max(target, 0)//1, {stores, stats}, fn i, {stores, stats} ->
      {store, buyer} = pick_store_and_buyer(stores, buyers)

      stats =
        if store && buyer do
          # Isolate this order's randomness (cart, opts, timestamp) in its OWN
          # deterministic sub-stream seeded from (store, buyer, day, index), then
          # restore the main stream for the next pick. This decouples per-order
          # RNG from the global stream entirely: an order's world is a pure
          # function of its identity, so two runs of the same seeded universe
          # build byte-identical worlds regardless of how much entropy any single
          # order happens to consume (trap 5).
          with_order_rng(store, buyer, day, i, fn ->
            place_order_for(store, buyer, day, total_days, stats)
          end)
        else
          stats
        end

      {stores, stats}
    end)
  end

  # Save the main RNG state, reseed deterministically for this order, run `fun`,
  # then restore the main state so the next store/buyer pick is unaffected. The
  # per-order seed is built from REPRODUCIBLE identity (the store SLUG and buyer
  # id, never the random DB UUID) so it's identical across runs.
  defp with_order_rng(store, buyer, day, index, fun) do
    saved = :rand.export_seed()
    seed = :erlang.phash2({store.slug, buyer.id, day, index})
    :rand.seed(:exsss, {seed, seed * 2 + 1, seed * 3 + 7})

    try do
      fun.()
    after
      if saved, do: :rand.seed(saved)
    end
  end

  # Poisson-ish jitter around the per-day mean so days aren't identical.
  defp orders_target(per_day) do
    jitter = Enum.random(-3..3)
    max(per_day + jitter, 1)
  end

  # ---- order placement -------------------------------------------------

  defp place_order_for(store, buyer, day, total_days, stats) do
    products = orderable_products(store.store_id)

    if products == [] do
      stats
    else
      token = buyer_token(buyer)
      items = build_cart(products)

      # inventory_only stores barely order — most attempts are dropped here so
      # their story is stock/status edits, not orders.
      cond do
        store.pain == "inventory_only" and :rand.uniform() > 0.1 ->
          stats

        true ->
          # Compute EVERYTHING random (opts + the backdated timestamp) BEFORE the
          # insert, so a blocked attempt consumes exactly the same RNG as a
          # successful one. Otherwise the first exhausted/paused block would shift
          # the stream (backdating's 3 rolls never happen) and re-runs diverge
          # (trap 5). The timestamp is applied only if a row is actually created.
          opts = order_opts(buyer)
          placed_at = simulated_datetime(day, total_days)
          do_create_order(store, token, items, opts, placed_at, stats)
      end
    end
  end

  defp do_create_order(store, token, items, opts, placed_at, stats) do
    case Orders.create_from_cart(store_struct(store), token, items, opts) do
      {:ok, %Order{} = order} ->
        backdate_order!(order, placed_at)
        bump(stats, :orders_created)

      {:error, :exhausted} ->
        # leads_exhausted pain: the cap is spent. Count the blocked attempt.
        bump(stats, :blocked_exhausted)

      {:error, :paused} ->
        # paused_vacation pain: store is on hold. Count the blocked attempt.
        bump(stats, :blocked_paused)

      {:error, :empty} ->
        stats

      {:error, _changeset} ->
        bump(stats, :order_errors)
    end
  end

  # Load the full Store row for create_from_cart (it reads name/whatsapp_phone
  # for the owner notification and re-fetches by id for the cap/paused check).
  # The built_store map only carries the id, so we materialize the struct here.
  defp store_struct(store) do
    Repo.get!(Store, store.store_id)
  end

  # ---- cart construction ----------------------------------------------

  # 1–3 lines from AVAILABLE products. Respect variants (pick one, apply delta),
  # sometimes attach a pickup slot. qty 1–3, capped by stock when stock > 0.
  defp build_cart(products) do
    line_count = Enum.random(1..min(3, length(products)))

    products
    |> Enum.shuffle()
    |> Enum.take(line_count)
    |> Enum.map(&cart_line/1)
  end

  defp cart_line(%Product{} = product) do
    {variant_id, variant_name, price_delta} = pick_variant(product)
    slot_label = pick_slot(product)
    qty = pick_qty(product)

    %{
      key: line_key(product.id, variant_id, slot_label),
      product_id: product.id,
      name: product.name,
      price: product.price,
      qty: qty,
      variant_id: variant_id,
      variant_name: variant_name,
      price_delta: price_delta,
      slot_label: slot_label
    }
  end

  defp pick_variant(%Product{variants: variants}) when is_list(variants) and variants != [] do
    in_stock = Enum.filter(variants, & &1.in_stock)
    pool = if in_stock == [], do: variants, else: in_stock
    v = Enum.random(pool)
    {v.id, v.name, v.price_delta || 0}
  end

  defp pick_variant(_), do: {nil, nil, 0}

  defp pick_slot(%Product{pickup_slots: slots}) when is_list(slots) and slots != [] do
    available = Enum.filter(slots, & &1.available)

    # Only sometimes attach a slot, and only an available one.
    if available != [] and :rand.uniform() < 0.5 do
      Enum.random(available).day_label
    else
      nil
    end
  end

  defp pick_slot(_), do: nil

  defp pick_qty(%Product{stock: stock}) when is_integer(stock) and stock > 0 do
    Enum.random(1..min(3, stock))
  end

  defp pick_qty(_), do: Enum.random(1..3)

  defp line_key(product_id, variant_id, slot_label) do
    Enum.join([product_id, variant_id || "-", slot_label || "-"], ":")
  end

  defp order_opts(buyer) do
    name = if :rand.uniform() < 0.8, do: buyer.name, else: nil
    note = if :rand.uniform() < 0.2, do: Enum.random(@notes), else: nil

    []
    |> maybe_kw(:customer_name, name)
    |> maybe_kw(:note, note)
  end

  # ---- status progression ----------------------------------------------

  # Walk every still-open order belonging to our sim stores one notch forward,
  # spread over days. ~70% end delivered, ~10% cancel early, rest stall.
  defp progress_open_orders(stores, day, total_days, bank, buyers, stats) do
    store_ids = Enum.map(stores, & &1.store_id)

    open =
      Order
      |> where_open(store_ids)
      |> Repo.all()
      # Final, FULLY reproducible total order in Elixir, by the stable
      # (UUID-free) order_roll and then content. Each order's progression outcome
      # is a pure function of its own roll, so iteration order doesn't change the
      # result — but a stable order keeps the run tidy and side effects ordered.
      |> Enum.sort_by(fn o -> {order_roll(o), o.cart_token, o.subtotal, o.placed_at} end)

    Enum.reduce(open, stats, fn order, stats ->
      progress_one(order, stores, day, total_days, bank, buyers, stats)
    end)
  end

  defp where_open(query, store_ids) do
    import Ecto.Query

    # DETERMINISTIC order (content-based, not DB physical order): completers'
    # `next_status` rolls consume RNG as they're processed, so the processing
    # sequence must repeat across runs even though order UUIDs differ (trap 5).
    from o in query,
      where: o.store_id in ^store_ids and o.status not in ["delivered", "cancelled"],
      order_by: [asc: o.placed_at, asc: o.cart_token, asc: o.subtotal, asc: o.items_hash],
      preload: [:items]
  end

  defp progress_one(%Order{} = order, stores, day, total_days, bank, buyers, stats) do
    store = Enum.find(stores, &(&1.store_id == order.store_id))

    roll = order_roll(order)
    # How many sim-days have elapsed since the order was placed: a completer
    # catches up that many steps in this pass, so an order from several days ago
    # is already (or nearly) delivered. One progression pass per day, but the
    # step COUNT scales with age — that's what lets a short window still produce
    # delivered orders while a long one paces naturally.
    elapsed = elapsed_sim_days(order, day, total_days)

    cond do
      # ~10% cancel while still early (pending/confirmed).
      roll < 0.10 and order.status in ["pending", "confirmed"] ->
        transition(store, order, "cancelled")
        bump(stats, :cancelled)

      # ~70% are "completers": advance toward delivered, catching up `elapsed`
      # steps (a same-day order advances one).
      roll < 0.80 ->
        steps = max(elapsed, 1)
        advance_completer(store, order, steps, bank, buyers, day, total_days, stats)

      # The rest stall mid-flow this pass (left for a later day or forever).
      true ->
        stats
    end
  end

  # Walk a completer forward up to `steps` notches, stopping at delivered. Fires
  # the post-delivery review hook exactly once, when it actually reaches it.
  #
  # IMPORTANT: progression consumes NO global RNG. Every branch here (the
  # awaiting_payment detour, the review decision, the bank pick, the reply) is
  # derived from STABLE per-order hashes, not `:rand`. If progression consumed
  # `:rand`, its consumption would scale with the (DB-order-dependent) count of
  # open orders and shift the order-placement stream, breaking determinism
  # (trap 5). Keeping it RNG-free decouples the two completely.
  defp advance_completer(_store, _order, 0, _bank, _buyers, _day, _total, stats), do: stats

  defp advance_completer(store, %Order{} = order, steps, bank, buyers, day, total_days, stats) do
    case next_status(order) do
      nil ->
        stats

      next ->
        case transition(store, order, next) do
          {:ok, updated} ->
            if next == "delivered" do
              maybe_review_after_delivery(store, updated, bank, buyers, day, total_days, stats)
            else
              advance_completer(store, updated, steps - 1, bank, buyers, day, total_days, stats)
            end

          _ ->
            stats
        end
    end
  end

  # Sim-days between the order's placed day and the current sim day. Relative to
  # the frozen run reference so it never depends on wall-clock drift.
  defp elapsed_sim_days(%Order{placed_at: placed_at}, day, total_days) do
    today = DateTime.add(base_now(), -(total_days - day) * 86_400, :second)
    Date.diff(DateTime.to_date(today), DateTime.to_date(placed_at))
  end

  # Forward step. The confirmed→awaiting_payment detour (~30%) is decided from a
  # STABLE per-order hash, not `:rand`, so progression stays RNG-free (see
  # advance_completer). Takes the order so it can hash its identity.
  defp next_status(%Order{status: "pending"}), do: "confirmed"

  defp next_status(%Order{status: "confirmed"} = order) do
    if stable_roll(order, "awaiting") < 0.30, do: "awaiting_payment", else: "ready"
  end

  defp next_status(%Order{status: "awaiting_payment"}), do: "ready"
  defp next_status(%Order{status: "ready"}), do: "delivered"
  defp next_status(%Order{}), do: nil

  defp transition(nil, _order, _status), do: {:error, :no_store}

  defp transition(store, %Order{} = order, status) do
    # update_status broadcasts over PubSub (running per the task's trap-1 setup,
    # already-started in tests). placed_at is left as backdated at creation.
    Orders.update_status(%Store{id: store.store_id}, order.id, status)
  end

  # ---- reviews ---------------------------------------------------------

  # Runs inside the RNG-free progression pass, so every decision here is a
  # STABLE per-order hash, not `:rand`: whether to review, which bank entry, and
  # (later) whether the owner replies.
  defp maybe_review_after_delivery(store, %Order{} = order, bank, buyers, day, total_days, stats) do
    buyer = buyer_for_token(buyers, order.cart_token)

    cond do
      is_nil(buyer) ->
        stats

      stable_roll(order, "review") >= buyer.review_probability ->
        stats

      true ->
        entry = pick_bank_entry(bank, store && store.category, order)
        do_create_review(store, order, buyer, entry, day, total_days, stats)
    end
  end

  # Prefer a bank entry whose category matches the store; fall back to any entry
  # so a store in an unrepresented category still gets reviewed. The choice is a
  # STABLE per-order index (no RNG) so progression stays reproducible.
  defp pick_bank_entry([], _category, _order), do: nil

  defp pick_bank_entry(bank, category, order) do
    matching =
      if is_binary(category) do
        Enum.filter(bank, &(&1.category == category))
      else
        []
      end

    pool = if matching == [], do: bank, else: matching
    idx = trunc(stable_roll(order, "bank") * length(pool)) |> min(length(pool) - 1)
    Enum.at(pool, idx)
  end

  defp do_create_review(_store, _order, _buyer, nil, _day, _total_days, stats), do: stats

  defp do_create_review(store, %Order{} = order, buyer, entry, day, total_days, stats) do
    attrs = %{
      "author_name" => buyer.name,
      "rating" => entry.rating,
      "text" => entry.text
    }

    case Storefront.create_review(%Store{id: store.store_id}, attrs, order.cart_token) do
      {:ok, %{review: review}} ->
        # Seed the review's backdated timestamp AND the owner-reply decision off
        # the ORDER's stable roll, never the review's own (create-time, run-
        # varying) placed_at — so both are reproducible (trap 5).
        backdate_review!(review, day, total_days, order)
        stats = bump(stats, :reviews)
        maybe_reply(store, order, stats)

      {:error, :already_reviewed} ->
        # The 1-review-per-token-per-store guard fired — expected when a buyer
        # has more than one delivered order at the same store. Count, don't crash.
        bump(stats, :reviews_blocked)

      {:error, _changeset} ->
        bump(stats, :review_errors)
    end
  end

  # Owner reply decision + which canned reply: STABLE hashes off the ORDER that
  # produced the review (its reproducible identity), so the decision is identical
  # run-to-run. We re-fetch the (single) review for this order's token+store to
  # get its id for the update.
  defp maybe_reply(store, %Order{} = order, stats) do
    if stable_roll(order, "reply") < (store.reply_rate || 0) do
      idx = trunc(stable_roll(order, "reply_text") * length(@owner_replies)) |> min(length(@owner_replies) - 1)
      reply = Enum.at(@owner_replies, idx)

      case latest_review(store.store_id, order.cart_token) do
        %{id: id} ->
          case Storefront.reply_review(%Store{id: store.store_id}, id, reply) do
            {:ok, _} -> bump(stats, :replies)
            _ -> stats
          end

        nil ->
          stats
      end
    else
      stats
    end
  end

  defp latest_review(store_id, cart_token) do
    import Ecto.Query

    Review
    |> where([r], r.store_id == ^store_id and r.cart_token == ^cart_token)
    |> limit(1)
    |> Repo.one()
  end

  # ---- pains: pre-day setup --------------------------------------------

  # leads_exhausted: seed a near-spent month so the first ~4 orders succeed and
  # the rest get {:error, :exhausted}. We set leads_used = cap - 4 in the CURRENT
  # period (so it isn't read as a stale month → 0).
  defp run_pain_setup(%{pain: "leads_exhausted"} = store, stats) do
    row = Repo.get!(Store, store.store_id)
    seed_used = max((row.leads_cap || 1000) - 4, 0)

    {:ok, _} =
      row
      |> Store.changeset(%{
        "leads_used" => seed_used,
        "leads_period" => Plans.current_period()
      })
      |> Repo.update()

    {store, stats}
  end

  defp run_pain_setup(store, stats), do: {store, stats}

  # ---- pains: mid-sim events -------------------------------------------

  defp run_pain_events(stores, day, total_days, stats) do
    Enum.map_reduce(stores, stats, fn store, stats ->
      apply_pain_event(store, day, total_days, stats)
    end)
  end

  # product_limit_upgrade: mid-sim, on the day we cross the limit, attempt an
  # 11th product on silver (asserts {:error, :plan_limit}), upgrade to gold, then
  # add 2–4 more products. Done once, at ~mid-sim.
  defp apply_pain_event(%{pain: "product_limit_upgrade", _upgraded: true} = store, _day, _total, stats) do
    {store, stats}
  end

  defp apply_pain_event(%{pain: "product_limit_upgrade"} = store, day, total, stats) do
    if day == mid_day(total) do
      stats = ensure_at_limit_then_upgrade(store, stats)
      {Map.put(store, :_upgraded, true), stats}
    else
      {store, stats}
    end
  end

  # product_limit_stuck: attempt the 11th product, record the rejection, stay
  # silver. Once.
  defp apply_pain_event(%{pain: "product_limit_stuck", _stuck: true} = store, _day, _total, stats) do
    {store, stats}
  end

  defp apply_pain_event(%{pain: "product_limit_stuck"} = store, day, total, stats) do
    if day == mid_day(total) do
      stats = attempt_over_limit(store, stats)
      {Map.put(store, :_stuck, true), stats}
    else
      {store, stats}
    end
  end

  # slug_moved: at ~mid-sim, change the slug; orders keep flowing on the new one.
  defp apply_pain_event(%{pain: "slug_moved", _moved: true} = store, _day, _total, stats) do
    {store, stats}
  end

  defp apply_pain_event(%{pain: "slug_moved", new_slug: new_slug} = store, day, total, stats)
       when is_binary(new_slug) do
    if day == mid_day(total) do
      case Owner.change_slug(%Store{} = Repo.get!(Store, store.store_id), new_slug) do
        {:ok, updated} ->
          {store |> Map.put(:slug, updated.slug) |> Map.put(:_moved, true), bump(stats, :slug_moves)}

        {:error, _} ->
          {Map.put(store, :_moved, true), stats}
      end
    else
      {store, stats}
    end
  end

  # paused_vacation: pause near day N-3; subsequent order attempts get blocked
  # (counted in do_create_order).
  defp apply_pain_event(%{pain: "paused_vacation", _paused: true} = store, _day, _total, stats) do
    {store, stats}
  end

  defp apply_pain_event(%{pain: "paused_vacation"} = store, day, total, stats) do
    if day == max(total - 3, 1) do
      {:ok, _} = Owner.set_paused(%Store{} = Repo.get!(Store, store.store_id), true)
      {Map.put(store, :_paused, true), stats}
    else
      {store, stats}
    end
  end

  # inventory_only: a few stock/status edits via Owner.update_product across days.
  defp apply_pain_event(%{pain: "inventory_only"} = store, day, _total, stats) do
    if rem(day, 2) == 0 do
      stats = tweak_inventory(store, stats)
      {store, stats}
    else
      {store, stats}
    end
  end

  defp apply_pain_event(store, _day, _total, stats), do: {store, stats}

  defp ensure_at_limit_then_upgrade(store, stats) do
    row = Repo.get!(Store, store.store_id)

    # The 11th product on silver MUST be rejected. (If the universe under-filled
    # the store we still try; a non-:plan_limit result is recorded but rare.)
    stats =
      case Owner.create_product(row, %{"name" => "Extra (bloqueado)", "price" => 9_900}) do
        {:error, :plan_limit} -> bump(stats, :limit_hits)
        {:ok, _} -> stats
        _ -> stats
      end

    {:ok, upgraded} = Owner.set_tier(row, "gold")

    # Add 2–4 more products now that the limit lifted.
    extra = Enum.random(2..4)

    Enum.each(1..extra, fn i ->
      Owner.create_product(upgraded, %{"name" => "Nuevo gold #{i}", "price" => 12_000 + i * 1000, "stock" => 10})
    end)

    bump(stats, :upgrades)
  end

  defp attempt_over_limit(store, stats) do
    row = Repo.get!(Store, store.store_id)

    case Owner.create_product(row, %{"name" => "Extra (rechazado)", "price" => 9_900}) do
      {:error, :plan_limit} -> bump(stats, :limit_hits)
      _ -> stats
    end
  end

  defp tweak_inventory(store, stats) do
    row = Repo.get!(Store, store.store_id)

    case Owner.list_products(row) do
      [] ->
        stats

      products ->
        product = Enum.random(products)
        new_stock = Enum.random(0..12)
        status = if new_stock == 0, do: "soldout", else: "available"

        case Owner.update_product(row, product.id, %{"stock" => new_stock, "status" => status}) do
          {:ok, _} -> bump(stats, :inventory_edits)
          _ -> stats
        end
    end
  end

  defp mid_day(total_days), do: max(div(total_days, 2), 1)

  # ---- backdating ------------------------------------------------------

  # create_from_cart stamped placed_at = now; rewrite it to the (precomputed)
  # simulated day. The timestamp is computed by the caller BEFORE the insert so
  # blocked and successful attempts consume identical RNG (see do_create_order).
  defp backdate_order!(%Order{} = order, %DateTime{} = placed_at) do
    order
    |> Ecto.Changeset.change(placed_at: placed_at)
    |> Repo.update!()
  end

  # Reviews are created DURING the RNG-free progression pass, so their backdated
  # timestamp must NOT consume global `:rand` (its hour/min/sec come from the
  # producing ORDER's stable hash instead). Otherwise the per-day review count —
  # which varies with deliveries — would shift the order-placement stream and
  # break determinism (trap 5). The DAY itself is the current sim day.
  defp backdate_review!(review, day, total_days, %Order{} = order) do
    review
    |> Ecto.Changeset.change(placed_at: stable_datetime(day, total_days, order))
    |> Repo.update!()
  end

  # Like simulated_datetime but hour/min/sec are derived from the producing
  # ORDER's stable hash (reproducible across runs), consuming no global RNG.
  defp stable_datetime(day, total_days, %Order{} = order) do
    days_ago = max(total_days - day + 1, 1)
    hour = @hour_min + trunc(stable_roll(order, "rh") * (@hour_max - @hour_min))
    minute = trunc(stable_roll(order, "rm") * 60)
    second = trunc(stable_roll(order, "rs") * 60)

    base_now()
    |> DateTime.add(-days_ago * 86_400, :second)
    |> Map.merge(%{hour: hour, minute: min(minute, 59), second: min(second, 59), microsecond: {0, 0}})
    |> DateTime.truncate(:second)
  end

  # Day d of N maps to (N - d) days before yesterday-ish, i.e. day N == yesterday,
  # day 1 == ~N days ago. Hours land in the open window [09:00, 21:00). Always in
  # the past (never today/future), so the timeline reads as real history.
  defp simulated_datetime(day, total_days) do
    # Floor at 1 so an order/review is ALWAYS at least yesterday — never today or
    # the future. The settle pass runs with day = total_days + 1, which would
    # otherwise land on today; clamping keeps the whole timeline in the past.
    days_ago = max(total_days - day + 1, 1)
    hour = Enum.random(@hour_min..(@hour_max - 1))
    minute = Enum.random(0..59)
    second = Enum.random(0..59)

    base_now()
    |> DateTime.add(-days_ago * 86_400, :second)
    |> Map.merge(%{hour: hour, minute: minute, second: second, microsecond: {0, 0}})
    |> DateTime.truncate(:second)
  end

  # The frozen run reference (see DayLoop.run). Falls back to start-of-today if
  # unset (defensive — every code path through run/4 sets it first).
  defp base_now do
    Process.get(:sim_base_now) || beginning_of_today()
  end

  # UTC midnight of the current day — the default, reproducible run reference.
  defp beginning_of_today do
    Date.utc_today()
    |> DateTime.new!(~T[00:00:00], "Etc/UTC")
    |> DateTime.truncate(:second)
  end

  # ---- store / buyer selection -----------------------------------------

  # Weighted pick: store by activity_weight, buyer by frequency_weight scaled up
  # when the store's category is one of the buyer's favorites.
  defp pick_store_and_buyer(stores, buyers) do
    orderable = Enum.filter(stores, &store_can_order?/1)

    store = weighted_pick(orderable, & &1.activity_weight)

    buyer =
      if store do
        weighted_pick(buyers, fn b -> buyer_weight(b, store.category) end)
      else
        nil
      end

    {store, buyer}
  end

  # A store with no available products, or one whose pain suppresses ordering,
  # is skipped for order generation. paused/exhausted still get attempts so the
  # blocked-count story is told (handled in place_order_for via create_from_cart).
  defp store_can_order?(%{pain: "new_empty"}), do: false
  defp store_can_order?(_), do: true

  defp buyer_weight(%{frequency_weight: w} = buyer, category) do
    base = w || 1.0

    if is_binary(category) and category in buyer.favorite_categories do
      base * 2.5
    else
      base
    end
  end

  defp weighted_pick([], _weight_fun), do: nil

  defp weighted_pick(items, weight_fun) do
    weights = Enum.map(items, fn it -> max(weight_fun.(it), 0.0001) end)
    total = Enum.sum(weights)
    target = :rand.uniform() * total

    items
    |> Enum.zip(weights)
    |> pick_at(target)
  end

  defp pick_at([{item, _w}], _target), do: item

  defp pick_at([{item, w} | rest], target) do
    if target <= w, do: item, else: pick_at(rest, target - w)
  end

  # ---- product availability --------------------------------------------

  # Orderable = visible + not soldout (soldout/hidden are skipped per the spec).
  defp orderable_products(store_id) do
    import Ecto.Query

    # Stable, CONTENT-based ordering (position, then name) so the seeded cart
    # shuffle sees the same product sequence on every run — products carry the
    # same content across runs even though their UUIDs differ, so without this a
    # re-run could shuffle a differently-ordered list and diverge (trap 5).
    Product
    |> where([p], p.store_id == ^store_id and p.visible == true and p.status not in ["soldout", "hidden"])
    |> order_by([p], asc: p.position, asc: p.name, asc: p.inserted_at)
    |> preload([:variants, :pickup_slots])
    |> Repo.all()
  end

  # ---- buyers / tokens -------------------------------------------------

  # Token = "sim-buyer-<id>": stable per buyer so the review-per-store guard
  # behaves, and so a --reset can target sim orders/reviews by token prefix.
  defp buyer_token(%{id: id}), do: "sim-buyer-#{id}"

  defp buyer_for_token(buyers, token) when is_binary(token) do
    Enum.find(buyers, fn b -> buyer_token(b) == token end)
  end

  defp buyer_for_token(_buyers, _token), do: nil

  # ---- deterministic per-order rolls -----------------------------------

  # A stable roll per order so the SAME order makes the SAME progression choice
  # every day it's considered (otherwise a "staller" could flip to "completer"
  # between days). Derived from REPRODUCIBLE order attributes — never the random
  # UUID — so two runs of the same seeded universe classify orders identically
  # (trap 5): cart_token + backdated placed_at (its hour/min/sec come from the
  # seeded RNG) + subtotal + items_hash. Yields a float in [0, 1).
  defp order_roll(%Order{} = order), do: stable_roll(order, "roll")

  # Salted variant: an independent stable roll off the same order identity, so
  # the cancel/complete decision, the awaiting_payment detour, the review
  # decision and the bank pick each get their OWN reproducible value without
  # consuming any global RNG (keeps the progression pass RNG-free — see
  # advance_completer).
  #
  # Seeded ONLY from fields that are reproducible across runs: cart_token, the
  # (deterministically backdated) placed_at, and subtotal. NOT items_hash — that
  # embeds product UUIDs, which differ every run, and would make progression
  # outcomes wobble run-to-run (trap 5).
  defp stable_roll(%Order{} = order, salt) do
    [salt, order.cart_token, DateTime.to_iso8601(order.placed_at), order.subtotal]
    |> Enum.map_join("|", &to_string/1)
    |> hash_to_unit()
  end

  defp hash_to_unit(seed) do
    <<n::32, _::binary>> = :crypto.hash(:md5, seed)
    n / 0xFFFFFFFF
  end

  # ---- stats -----------------------------------------------------------

  defp new_stats do
    %{
      orders_created: 0,
      cancelled: 0,
      reviews: 0,
      reviews_blocked: 0,
      replies: 0,
      blocked_exhausted: 0,
      blocked_paused: 0,
      limit_hits: 0,
      upgrades: 0,
      slug_moves: 0,
      inventory_edits: 0,
      order_errors: 0,
      review_errors: 0
    }
  end

  defp bump(stats, key), do: Map.update!(stats, key, &(&1 + 1))

  # Attach the final per-status order counts (read straight from the DB so the
  # summary reflects reality after all progression) keyed by sim store ids.
  defp finalize(stats, built_stores) do
    import Ecto.Query

    store_ids = Enum.map(built_stores, & &1.store_id)

    by_status =
      Order
      |> where([o], o.store_id in ^store_ids)
      |> group_by([o], o.status)
      |> select([o], {o.status, count(o.id)})
      |> Repo.all()
      |> Map.new()

    Map.put(stats, :orders_by_status, by_status)
  end

  defp maybe_kw(kw, _key, nil), do: kw
  defp maybe_kw(kw, key, value), do: Keyword.put(kw, key, value)
end
