defmodule MyoningApiWeb.HealthController do
  use MyoningApiWeb, :controller

  def show(conn, _params) do
    json(conn, %{
      service: "myoning-storefront-api",
      status: "ok",
      version: "0.1.0",
      now: DateTime.utc_now()
    })
  end
end
