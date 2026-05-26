defmodule MyoningApiWeb.PageLive do
  @moduledoc """
  Phase 1 smoke page — verifies the LiveView + Tailwind foundation boots and
  renders with the myoning design system. Replaced by the real storefront in
  Phase 2.
  """
  use MyoningApiWeb, :live_view

  @impl true
  def mount(_params, _session, socket) do
    {:ok, assign(socket, page_title: "myoning")}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="flex min-h-screen flex-col items-center justify-center px-6 text-center">
      <div class="flex h-24 w-24 items-center justify-center rounded-3xl bg-gradient-to-br from-caramel to-caramel-dark shadow-sm">
        <span class="font-display text-5xl font-bold text-white">m</span>
      </div>
      <h1 class="mt-6 font-display text-4xl font-bold text-ink">myoning</h1>
      <p class="mt-2 text-ink-soft">Tu tienda en un link</p>
      <p class="mt-10 rounded-full bg-caramel-soft px-4 py-1.5 text-sm font-semibold text-caramel-dark">
        LiveView + Tailwind funcionando ✓
      </p>
    </div>
    """
  end
end
