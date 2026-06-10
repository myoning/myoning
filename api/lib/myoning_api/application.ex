defmodule MyoningApi.Application do
  # See https://hexdocs.pm/elixir/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      MyoningApiWeb.Telemetry,
      MyoningApi.Repo,
      {DNSCluster, query: Application.get_env(:myoning_api, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: MyoningApi.PubSub},
      # Owns the ETS table for rate limiting; must start before the endpoint
      # serves requests so the table exists for the first hit.
      MyoningApi.RateLimiter,
      # Owns the ETS table for buyer shopping carts (same reasoning).
      MyoningApi.Cart,
      # Fire-and-forget side effects (owner WhatsApp notifications): failures
      # must never take an order down with them.
      {Task.Supervisor, name: MyoningApi.TaskSupervisor},
      # Start to serve requests, typically the last entry
      MyoningApiWeb.Endpoint
    ]

    # See https://hexdocs.pm/elixir/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: MyoningApi.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    MyoningApiWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
