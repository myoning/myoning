defmodule MyoningApi.Sim.Engine do
  @moduledoc """
  Orchestrates a simulation run: load universe → (optional reset) → build stores
  → replay the day loop → summarize.

  The Mix task is a thin shell around `run/1`. Tests call `run/1` directly with
  an inline universe (no JSON files needed) and a small, injectable order volume.

  Determinism: `run/1` seeds `:rand` once (exsss, fixed seed) BEFORE building or
  simulating, so a given universe + options always produces the same world.
  Re-running with `reset: true` first purges prior sim data, so the whole run is
  idempotent.
  """

  alias MyoningApi.Repo
  alias MyoningApi.Sim.{Builder, DayLoop, Loader, Reset, Summary}

  @doc """
  Run a simulation.

  Options:

    * `:universe` — directory of JSON files (default `priv/sim`). Ignored when
      `:inline_universe` is given.
    * `:inline_universe` — an already-decoded universe map (test path). Takes
      precedence over `:universe`.
    * `:days` — number of days to replay (default 30).
    * `:orders_per_day` — mean orders/day (default 34; lower it in tests).
    * `:reset` — purge prior sim data before building (default false).
    * `:io` — `:print` to write the summary to stdout (task), `:silent` to skip
      (tests). Default `:silent`.

  Returns `{:ok, summary_map}`.
  """
  def run(opts \\ []) do
    seed_rand()

    universe = load_universe(opts)

    if Keyword.get(opts, :reset, false) do
      Reset.purge(universe.stores)
    end

    {built, build_warnings} = Builder.build(universe.stores)

    stats =
      DayLoop.run(built, universe.buyers, universe.review_bank,
        days: Keyword.get(opts, :days, 30),
        orders_per_day: Keyword.get(opts, :orders_per_day, 34)
      )

    summary =
      Summary.build(
        universe: universe,
        built: built,
        stats: stats,
        warnings: universe.warnings ++ build_warnings,
        days: Keyword.get(opts, :days, 30)
      )

    if Keyword.get(opts, :io, :silent) == :print do
      IO.puts(Summary.format(summary))
    end

    {:ok, summary}
  end

  # Fixed seed so re-runs build the same world (trap 5).
  defp seed_rand do
    :rand.seed(:exsss, {42, 42, 42})
  end

  defp load_universe(opts) do
    case Keyword.get(opts, :inline_universe) do
      nil ->
        dir = Keyword.get(opts, :universe, default_universe_dir())
        Loader.load(dir)

      %{} = inline ->
        Loader.normalize(inline)
    end
  end

  defp default_universe_dir do
    Application.app_dir(:myoning_api, "priv/sim")
  rescue
    # In some run contexts the app dir isn't resolvable; fall back to the repo.
    _ -> Path.join([File.cwd!(), "priv", "sim"])
  end

  @doc false
  # Exposed for the task's prod guard reuse / tests.
  def repo, do: Repo
end
