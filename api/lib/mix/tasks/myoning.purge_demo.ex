defmodule Mix.Tasks.Myoning.PurgeDemo do
  @shortdoc "Delete every demo scenario store (staging only)"
  @moduledoc """
  Removes all `MyoningApi.Storefront.Scenarios` demo stores (children cascade
  via on_delete: :delete_all). Safe: only the `demo-` prefixed slugs are
  touched, never real stores.

      MIX_ENV=prod mix myoning.purge_demo

  Starts only the Repo, so it never binds the HTTP port.
  """
  use Mix.Task

  @requirements ["app.config"]

  @impl Mix.Task
  def run(_args) do
    {:ok, _, _} =
      Ecto.Migrator.with_repo(MyoningApi.Repo, fn _repo ->
        count = MyoningApi.Storefront.Scenarios.purge_all()
        Mix.shell().info("purged #{count} demo stores")
      end)
  end
end
