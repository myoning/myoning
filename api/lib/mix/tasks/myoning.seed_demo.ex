defmodule Mix.Tasks.Myoning.SeedDemo do
  @shortdoc "Seed the demo scenario catalog into the current DB (staging only)"
  @moduledoc """
  Inserts every `MyoningApi.Storefront.Scenarios` store into the configured
  database. Intended for the STAGING environment — never run against prod.
  Re-runnable: skips slugs that already exist.

      # on the VPS, staging env:
      cd /opt/myoning-staging-api/api
      set -a && source .env.staging && set +a
      MIX_ENV=prod mix myoning.seed_demo

  Starts only the Repo (via `Ecto.Migrator.with_repo`), so it never binds the
  HTTP port and is safe to run while the staging service is up.
  """
  use Mix.Task

  @requirements ["app.config"]

  @impl Mix.Task
  def run(_args) do
    {:ok, _, _} =
      Ecto.Migrator.with_repo(MyoningApi.Repo, fn _repo ->
        stores = MyoningApi.Storefront.Scenarios.seed_all()
        Mix.shell().info("seeded #{length(stores)} demo stores")
      end)
  end
end
