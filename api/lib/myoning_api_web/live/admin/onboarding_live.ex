defmodule MyoningApiWeb.Admin.OnboardingLive do
  @moduledoc """
  Create-a-store flow for a brand-new owner. The link (slug) is derived from the
  name automatically, with an optional manual override and a live availability
  check, so a neighbor can stand up their vitrina in under a minute.
  """
  use MyoningApiWeb, :live_view

  import MyoningApiWeb.AdminComponents

  alias MyoningApi.{Owner, Slug, Storefront}
  alias MyoningApi.Storefront.Store

  @impl true
  def mount(_params, _session, socket) do
    owner = socket.assigns.current_owner
    cs = Store.owner_changeset(%Store{whatsapp_phone: owner.phone_e164}, %{})

    {:ok,
     assign(socket,
       page_title: gettext("Crea tu tienda"),
       customizing?: false,
       slug: "",
       taken?: false,
       form: to_form(cs, as: :store)
     )}
  end

  @impl true
  def handle_event("validate", %{"store" => params}, socket),
    do: {:noreply, apply_params(socket, params)}

  def handle_event("toggle-custom", _params, socket),
    do: {:noreply, assign(socket, customizing?: !socket.assigns.customizing?)}

  def handle_event("save", %{"store" => params}, socket) do
    slug = effective_slug(socket, params)
    owner = socket.assigns.current_owner

    case Owner.create_store(owner, Map.put(params, "slug", slug)) do
      {:ok, store} ->
        {:noreply,
         socket
         |> put_flash(:info, gettext("¡Tu tienda está lista! Ahora agrega tus productos."))
         |> push_navigate(to: ~p"/admin/#{store.slug}/products")}

      {:error, %Ecto.Changeset{} = cs} ->
        {:noreply,
         socket
         |> assign(form: to_form(cs, as: :store), slug: slug, taken?: slug_taken?(cs, slug))
         |> put_flash(:error, gettext("Revisa los campos marcados."))}
    end
  end

  defp apply_params(socket, params) do
    slug = effective_slug(socket, params)
    cs = %Store{} |> Store.owner_changeset(Map.put(params, "slug", slug)) |> Map.put(:action, :validate)
    assign(socket, form: to_form(cs, as: :store), slug: slug, taken?: slug_taken?(cs, slug))
  end

  # Slug follows the name unless the owner opted to type their own.
  defp effective_slug(socket, params) do
    if socket.assigns.customizing?,
      do: params["slug"] || "",
      else: Slug.slugify(params["name"] || "")
  end

  # Only meaningful once the slug is otherwise valid (the changeset already
  # flags format/reserved errors); then a DB hit tells us if it's free —
  # counting slugs parked in a moving window, not just live ones.
  defp slug_taken?(%Ecto.Changeset{} = cs, slug) do
    slug != "" and cs.errors[:slug] == nil and Storefront.slug_taken?(slug)
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="mx-auto w-full max-w-xl px-4 pb-28 pt-8">
      <.link
        navigate={~p"/admin"}
        class="mb-4 inline-flex items-center gap-1 text-sm text-ink-soft transition hover:text-ink"
      >
        ← {gettext("Mi panel")}
      </.link>

      <header class="mb-6">
        <p class="text-xs font-semibold uppercase tracking-[0.18em] text-caramel-dark">{gettext("Nueva tienda")}</p>
        <h1 class="mt-1 font-display text-3xl font-bold leading-tight text-ink">{gettext("Crea tu tienda")}</h1>
        <p class="mt-1 text-sm text-ink-soft">
          {gettext("En un minuto tienes tu vitrina con un link para compartir por WhatsApp.")}
        </p>
      </header>

      <form phx-change="validate" phx-submit="save" class="space-y-5">
        <.input
          field={@form[:name]}
          label={gettext("¿Cómo se llama tu tienda?")}
          required
          autocomplete="off"
          placeholder={gettext("Ej: Las tortas de Vero")}
        />

        <div class="rounded-2xl border border-mo-border bg-white p-4">
          <div class="flex items-center justify-between">
            <p class="text-xs font-medium text-ink-muted">{gettext("Tu link")}</p>
            <button type="button" phx-click="toggle-custom" class="text-xs font-medium text-caramel-dark hover:underline">
              {if @customizing?, do: gettext("Usar automático"), else: gettext("Personalizar")}
            </button>
          </div>
          <p class="mt-1 font-display font-bold text-ink">
            myoning.com/<span class="text-caramel-dark">{if @slug == "", do: gettext("tu-tienda"), else: @slug}</span>
          </p>

          <div :if={@customizing?} class="mt-3">
            <.input field={@form[:slug]} placeholder={gettext("mi-tienda")} hint={gettext("Solo minúsculas, números y guiones.")} />
          </div>

          <p :if={@slug != "" and @taken?} class="mt-2 text-xs font-medium text-danger-ink">
            {gettext("Ese link ya está en uso, prueba otro.")}
          </p>
          <p
            :if={@slug != "" and not @taken? and @form[:slug].errors == []}
            class="mt-2 text-xs font-medium text-success-ink"
          >
            {gettext("Disponible ✓")}
          </p>
        </div>

        <.input field={@form[:category]} label={gettext("¿Qué vendes?")} placeholder={gettext("Ej: Tortas, Velas, Sushi")} />

        <div class="grid grid-cols-2 gap-3">
          <.input field={@form[:city]} label={gettext("Comuna")} placeholder={gettext("Ej: Providencia")} />
          <.input field={@form[:building]} label={gettext("Edificio / sector")} placeholder={gettext("Ej: Torre A")} />
        </div>

        <.input
          field={@form[:whatsapp_phone]}
          type="tel"
          label={gettext("WhatsApp para pedidos")}
          placeholder="+56 9 1234 5678"
          hint={gettext("Aquí te llegan los pedidos de tus clientes.")}
        />

        <.input
          field={@form[:description]}
          type="textarea"
          label={gettext("Descripción corta")}
          rows="2"
          placeholder={gettext("Lo que aparece bajo tu nombre")}
        />

        <button
          type="submit"
          class="w-full rounded-xl bg-caramel py-3.5 font-semibold text-white shadow-sm transition hover:bg-caramel-dark"
        >
          {gettext("Crear mi tienda")}
        </button>
      </form>
    </div>
    """
  end
end
