defmodule MyoningApiWeb.Admin.MetricsLive do
  @moduledoc "At-a-glance numbers for the store. Honest: no fake data."
  use MyoningApiWeb, :live_view

  import MyoningApiWeb.AdminComponents

  alias MyoningApi.{Orders, Owner, Plans}
  alias MyoningApiWeb.OwnerAuth

  @impl true
  def mount(%{"store_slug" => slug}, _session, socket) do
    case OwnerAuth.owned_store(socket.assigns.current_owner, slug) do
      {:ok, store} ->
        products = Owner.list_products(store)

        {:ok,
         assign(socket,
           store: store,
           active_tab: :metrics,
           page_title: gettext("Métricas") <> " · " <> store.name,
           total_products: length(products),
           visible_products: Enum.count(products, & &1.visible),
           orders_count: Orders.count_for_store(store),
           free_upgrade: Plans.free_upgrade_enabled?()
         )}

      :error ->
        {:ok, socket |> put_flash(:error, gettext("Esa tienda no es tuya.")) |> push_navigate(to: ~p"/admin")}
    end
  end

  @impl true
  def handle_event("upgrade", %{"tier" => tier}, socket) do
    if Plans.free_upgrade_enabled?() do
      case Owner.set_tier(socket.assigns.store, tier) do
        {:ok, store} ->
          {:noreply,
           socket
           |> assign(store: store)
           |> put_flash(:info, gettext("Plan cambiado a %{tier} (SOLO STG).", tier: Plans.label(store.tier)))}

        _ ->
          {:noreply, put_flash(socket, :error, gettext("No se pudo cambiar el plan."))}
      end
    else
      {:noreply, socket}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <.admin_shell store={@store} active={:metrics} title={gettext("Métricas")} subtitle={@store.name}>
      <div class="mb-4 rounded-2xl border border-mo-border bg-white p-4">
        <p class="text-xs font-medium text-ink-muted">{gettext("Tu plan")}</p>
        <span class={["mt-1 inline-block rounded-full px-3 py-1 text-sm font-bold", tier_badge(@store.tier)]}>
          {Plans.label(@store.tier)}
        </span>
        <ul class="mt-3 space-y-1">
          <li :for={f <- Plans.features(@store.tier)} class="text-sm text-ink-soft">· {f}</li>
        </ul>

        <div :if={@free_upgrade} class="mt-4 border-t border-mo-border pt-3">
          <p class="mb-2 text-xs">
            <span class="rounded-full bg-warn-bg px-2 py-0.5 font-bold text-warn-ink">SOLO STG</span>
            <span class="text-ink-muted"> {gettext("cambiar de plan sin cobrar")}</span>
          </p>
          <div class="flex flex-wrap gap-2">
            <button
              :for={t <- Plans.tiers()}
              :if={t != @store.tier}
              type="button"
              phx-click="upgrade"
              phx-value-tier={t}
              class="rounded-full border border-mo-border px-3 py-1.5 text-xs font-semibold text-ink-soft transition hover:border-caramel hover:text-caramel-dark"
            >
              {gettext("Cambiar a %{tier}", tier: Plans.label(t))}
            </button>
          </div>
        </div>

        <div :if={!@free_upgrade and @store.tier != "diamond"} class="mt-4 border-t border-mo-border pt-3">
          <a
            href={"https://wa.me/56936641207?text=" <> URI.encode(gettext("Hola, quiero mejorar el plan de mi tienda") <> " myoning.com/" <> @store.slug)}
            target="_blank"
            rel="noopener"
            class="text-sm font-semibold text-caramel-dark hover:underline"
          >
            {gettext("¿Quieres mejorar tu plan? Escríbenos →")}
          </a>
        </div>
      </div>

      <div class="grid grid-cols-2 gap-3">
        <.stat label={gettext("Pedidos")} value={Integer.to_string(@orders_count)} />
        <.stat label={gettext("Productos visibles")} value={"#{@visible_products}/#{@total_products}"} />
        <.stat label={gettext("Ventas")} value={Integer.to_string(@store.sales_count)} />
        <.stat label={gettext("Calificación")} value={"★ #{rating_str(@store.rating)}"} />
        <.stat label={gettext("Reseñas")} value={Integer.to_string(@store.review_count)} />
        <.stat label={gettext("Contactos este mes")} value={"#{Plans.leads_used_now(@store)}/#{@store.leads_cap}"} />
        <.stat label={gettext("Años en el edificio")} value={Integer.to_string(@store.years_active)} />
      </div>

      <.link
        navigate={~p"/admin/#{@store.slug}/orders"}
        class="mt-4 flex items-center justify-between rounded-2xl border border-mo-border bg-white px-4 py-4 transition hover:border-caramel"
      >
        <span class="text-sm font-medium text-ink">{gettext("Ver todos los pedidos")}</span>
        <span class="text-ink-muted">→</span>
      </.link>
    </.admin_shell>
    """
  end

  attr :label, :string, required: true
  attr :value, :string, required: true

  defp stat(assigns) do
    ~H"""
    <div class="rounded-2xl border border-mo-border bg-white p-4">
      <p class="font-display text-2xl font-bold text-ink">{@value}</p>
      <p class="mt-0.5 text-xs text-ink-muted">{@label}</p>
    </div>
    """
  end

  defp tier_badge("gold"), do: "bg-caramel-soft text-caramel-dark"
  defp tier_badge("diamond"), do: "bg-ink text-cream"
  defp tier_badge(_), do: "bg-cream-soft text-ink-soft"
end
