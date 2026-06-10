defmodule Mix.Tasks.Myoning.Simulate do
  @shortdoc "Replay realistic activity from a JSON universe into the DB (never prod)"
  @moduledoc """
  Bring the staging database to life: read a JSON "universe" (stores, buyers, a
  review bank) and replay ~N days of realistic activity against the REAL
  contexts — the exact code paths the UI uses (orders, reviews, tier changes,
  pauses, slug moves, plan-limit upgrades).

      # local (dockerized dev), default universe priv/sim, 30 days:
      docker compose -f api/compose.yaml exec -T dev mix myoning.simulate

      # on the VPS (staging env), reset prior sim data then rebuild:
      cd /opt/myoning-staging-api/api
      set -a && source .env.staging && set +a
      MIX_ENV=prod mix myoning.simulate --reset --days 30

  Flags:

    * `--days N`            number of days to replay (default 30)
    * `--reset`            purge prior sim data before building (idempotent)
    * `--universe PATH`     directory of JSON files (default `priv/sim`)
    * `--orders-per-day N`  mean orders/day (default 34)

  Safety: this task REFUSES to run against production (`PHX_HOST=myoning.com`)
  and exits non-zero. There is no `--force` escape hatch.

  Like the demo seed, it starts only the Repo (via `Ecto.Migrator.with_repo`),
  so it never binds the HTTP port and is safe while the staging service is up.
  Because the order/review paths broadcast over `MyoningApi.PubSub` — which is
  NOT started under `with_repo` — the task starts that one process itself.
  """
  use Mix.Task

  @requirements ["app.config"]

  @switches [days: :integer, reset: :boolean, universe: :string, orders_per_day: :integer]

  @impl Mix.Task
  def run(argv) do
    {opts, _argv, _invalid} = OptionParser.parse(argv, switches: @switches)

    refuse_in_prod!()
    ensure_pubsub!()

    run_opts =
      [
        days: Keyword.get(opts, :days, 30),
        orders_per_day: Keyword.get(opts, :orders_per_day, 34),
        reset: Keyword.get(opts, :reset, false),
        io: :print
      ]
      |> put_universe(opts[:universe])

    {:ok, _, _} =
      Ecto.Migrator.with_repo(MyoningApi.Repo, fn _repo ->
        {:ok, _summary} = MyoningApi.Sim.Engine.run(run_opts)
        :ok
      end)
  end

  # Hard production guard. No override.
  defp refuse_in_prod! do
    if System.get_env("PHX_HOST") == "myoning.com" do
      Mix.shell().error("""
      Refusing to run myoning.simulate against PRODUCTION (PHX_HOST=myoning.com).
      This task fabricates stores, owners, orders and reviews — it must only ever
      touch dev or staging. There is no --force.
      """)

      exit({:shutdown, 1})
    end
  end

  # The order/review write paths broadcast over MyoningApi.PubSub. Under
  # `with_repo` the full app supervision tree isn't started, so PubSub may be
  # absent — start it here. But depending on how the task is invoked the app
  # CAN already be up (mix auto-starts the current app unless `--no-start`,
  # and tests run the whole tree), in which case PubSub is already registered.
  # Check for it first and only start it when missing: a second start attempt
  # fails deep inside the PubSub child (name clash) rather than as a clean
  # `:already_started`, so guarding on the registered name is the robust path.
  defp ensure_pubsub! do
    if is_nil(Process.whereis(MyoningApi.PubSub)) do
      # The PubSub PG2 adapter needs the :phoenix_pubsub application started
      # (it owns the :pg scope the adapter joins). Under bare `with_repo` that
      # app isn't up, so start it first, then start our named instance.
      {:ok, _} = Application.ensure_all_started(:phoenix_pubsub)

      case Supervisor.start_link([{Phoenix.PubSub, name: MyoningApi.PubSub}], strategy: :one_for_one) do
        {:ok, _pid} -> :ok
        {:error, {:already_started, _pid}} -> :ok
        {:error, {{:already_started, _pid}, _}} -> :ok
      end
    else
      :ok
    end
  end

  defp put_universe(run_opts, nil), do: run_opts
  defp put_universe(run_opts, dir), do: Keyword.put(run_opts, :universe, dir)
end
