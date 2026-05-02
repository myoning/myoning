defmodule MyoningApi.Repo do
  use Ecto.Repo,
    otp_app: :myoning_api,
    adapter: Ecto.Adapters.Postgres
end
