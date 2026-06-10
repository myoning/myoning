defmodule MyoningApiWeb.Admin.DashboardLive do
  @moduledoc "Admin landing: the owner's store(s). Tap one to manage it."
  use MyoningApiWeb, :live_view

  import MyoningApiWeb.AdminComponents

  alias MyoningApi.{Owner, Storefront}

  @impl true
  def mount(_params, _session, socket) do
    stores = Owner.list_stores(socket.assigns.current_owner)
    # Store avatars: the store's own photo, else a product photo (same fallback
    # as the buyer Vitrina), else initials. Mirrors "images, not 'ET' initials".
    covers = Storefront.cover_image_map(Enum.map(stores, & &1.id))
    {:ok, assign(socket, stores: stores, covers: covers, page_title: gettext("Mi panel"))}
  end

  @impl true
  def handle_event("save-name", %{"display_name" => name}, socket) do
    case MyoningApi.Auth.update_display_name(socket.assigns.current_owner, name) do
      {:ok, owner} ->
        {:noreply,
         socket
         |> assign(current_owner: owner)
         |> put_flash(:info, gettext("Guardamos tu nombre."))}

      {:error, _} ->
        {:noreply, put_flash(socket, :error, gettext("No se pudo guardar."))}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <.admin_shell
      title={gettext("Mis tiendas")}
      subtitle={@current_owner.display_name || @current_owner.phone_e164}
    >
      <:actions>
        <.link
          navigate={~p"/admin/new"}
          class="rounded-full bg-caramel px-3 py-1.5 text-sm font-semibold text-white transition hover:bg-caramel-dark"
        >
          + {gettext("Nueva")}
        </.link>
        <.link
          href={~p"/admin/logout"}
          method="delete"
          class="text-sm font-medium text-ink-soft transition hover:text-ink"
        >
          {gettext("Salir")}
        </.link>
      </:actions>

      <.empty_state
        :if={@stores == []}
        title={gettext("Aún no tienes una tienda")}
        body={gettext("Crea tu vitrina en un minuto y empieza a recibir pedidos por WhatsApp.")}
      >
        <.link
          navigate={~p"/admin/new"}
          class="inline-block rounded-xl bg-caramel px-5 py-2.5 text-sm font-semibold text-white transition hover:bg-caramel-dark"
        >
          {gettext("Crear mi tienda")}
        </.link>
      </.empty_state>

      <form phx-submit="save-name" class="mb-4 rounded-2xl border border-mo-border bg-white p-4">
        <label class="mb-1 block text-xs font-medium text-ink-muted">{gettext("Tu nombre")}</label>
        <div class="flex gap-2">
          <input
            type="text"
            name="display_name"
            value={@current_owner.display_name}
            placeholder={gettext("Como te verán tus clientes")}
            maxlength="60"
            class="min-w-0 flex-1 rounded-xl border border-mo-border bg-white px-3 py-2 text-sm text-ink placeholder:text-ink-muted focus:border-caramel focus:outline-none"
          />
          <button type="submit" class="shrink-0 rounded-xl bg-caramel px-4 text-sm font-semibold text-white hover:bg-caramel-dark">
            {gettext("Guardar")}
          </button>
        </div>
      </form>

      <div :if={@stores != []} class="space-y-3">
        <.link
          :for={s <- @stores}
          navigate={~p"/admin/#{s.slug}/products"}
          class="flex items-center gap-3 rounded-2xl border border-mo-border bg-white p-4 shadow-sm transition hover:border-caramel"
        >
          <% avatar = if(s.image_url not in [nil, ""], do: s.image_url, else: @covers[s.id]) %>
          <span
            :if={avatar}
            class="h-12 w-12 shrink-0 rounded-full bg-cover bg-center ring-1 ring-mo-border"
            style={"background-image: url('#{avatar}');"}
          >
          </span>
          <span
            :if={!avatar}
            class="flex h-12 w-12 shrink-0 items-center justify-center rounded-full bg-caramel-soft font-display font-bold text-caramel-dark"
          >
            {initials(s.name)}
          </span>
          <div class="min-w-0 flex-1">
            <p class="truncate font-display font-bold text-ink">{tier_mark(s.tier)} {s.name}</p>
            <p class="truncate text-sm text-ink-muted">myoning.com/{s.slug}</p>
          </div>
          <span class="text-ink-muted">→</span>
        </.link>
      </div>
    </.admin_shell>
    """
  end
end
