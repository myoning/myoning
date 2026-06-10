defmodule MyoningApi.Sim.Summary do
  @moduledoc """
  Builds and formats the end-of-run summary: how big the world is and what the
  day loop did to it (orders by status, reviews, replies, and what each pain
  blocked). Pure data + string formatting — no DB writes.
  """

  import Ecto.Query

  alias MyoningApi.Repo
  alias MyoningApi.Storefront.Product

  @doc "Assemble the summary map from the run's pieces."
  def build(parts) do
    universe = Keyword.fetch!(parts, :universe)
    built = Keyword.fetch!(parts, :built)
    stats = Keyword.fetch!(parts, :stats)
    warnings = Keyword.get(parts, :warnings, [])
    days = Keyword.get(parts, :days, 30)

    store_ids = Enum.map(built, & &1.store_id)
    {new_stores, existing_stores} = Enum.split_with(built, &(not &1.existing))

    %{
      days: days,
      universe_stores: length(universe.stores),
      buyers: length(universe.buyers),
      review_bank_entries: length(universe.review_bank),
      stores_built: length(built),
      new_stores: length(new_stores),
      existing_stores: length(existing_stores),
      products: count_products(store_ids),
      orders_total: total_orders(stats),
      orders_by_status: Map.get(stats, :orders_by_status, %{}),
      reviews: stats.reviews,
      reviews_blocked: stats.reviews_blocked,
      replies: stats.replies,
      cancelled: stats.cancelled,
      blocked_exhausted: stats.blocked_exhausted,
      blocked_paused: stats.blocked_paused,
      limit_hits: stats.limit_hits,
      upgrades: stats.upgrades,
      slug_moves: stats.slug_moves,
      inventory_edits: stats.inventory_edits,
      order_errors: stats.order_errors,
      review_errors: stats.review_errors,
      warnings: warnings
    }
  end

  defp count_products([]), do: 0

  defp count_products(store_ids) do
    Product
    |> where([p], p.store_id in ^store_ids)
    |> Repo.aggregate(:count)
  end

  defp total_orders(stats) do
    stats
    |> Map.get(:orders_by_status, %{})
    |> Map.values()
    |> Enum.sum()
  end

  @statuses ~w(pending confirmed awaiting_payment ready delivered cancelled)

  @doc "Render the summary as a tidy multi-line block for the task's stdout."
  def format(summary) do
    status_lines =
      @statuses
      |> Enum.map(fn s ->
        "      #{String.pad_trailing(s, 18)} #{Map.get(summary.orders_by_status, s, 0)}"
      end)
      |> Enum.join("\n")

    warning_block =
      case summary.warnings do
        [] -> "    (none)"
        list -> list |> Enum.map(&("    - " <> &1)) |> Enum.join("\n")
      end

    """
    ── myoning simulation summary ──────────────────────────────
      window:              #{summary.days} days
      universe stores:     #{summary.universe_stores} (#{summary.buyers} buyers, #{summary.review_bank_entries} review-bank entries)
      stores built:        #{summary.stores_built} (#{summary.new_stores} new, #{summary.existing_stores} existing)
      products:            #{summary.products}

      orders (total):      #{summary.orders_total}
    #{status_lines}

      reviews created:     #{summary.reviews}  (blocked by 1-per-store: #{summary.reviews_blocked})
      owner replies:       #{summary.replies}

      pain outcomes:
        blocked (exhausted leads): #{summary.blocked_exhausted}
        blocked (paused):          #{summary.blocked_paused}
        product-limit hits:        #{summary.limit_hits}
        tier upgrades:             #{summary.upgrades}
        slug moves:                #{summary.slug_moves}
        inventory edits:           #{summary.inventory_edits}

      errors (should be 0): orders #{summary.order_errors}, reviews #{summary.review_errors}

      warnings tolerated in the universe:
    #{warning_block}
    ────────────────────────────────────────────────────────────
    """
  end
end
