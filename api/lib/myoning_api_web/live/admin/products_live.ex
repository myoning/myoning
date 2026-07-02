defmodule MyoningApiWeb.Admin.ProductsLive do
  @moduledoc """
  Manage a store's catalog: list, create, edit, delete, toggle visibility, and
  upload a real photo. The photo upload is the point — owners replace the
  placeholder art with their own product pictures.
  """
  use MyoningApiWeb, :live_view

  import MyoningApiWeb.AdminComponents

  alias MyoningApi.Owner
  alias MyoningApi.Storefront.Product
  alias MyoningApiWeb.OwnerAuth

  # Status option labels are localized at render time via status_options/0
  # (a module attribute would freeze the locale at compile). The values are
  # English status keys; only the labels translate.
  defp status_options do
    [
      {gettext("Disponible"), "available"},
      {gettext("Quedan pocas"), "lowstock"},
      {gettext("Agotado"), "soldout"},
      {gettext("Por encargo"), "oncommission"},
      {gettext("Oculto"), "hidden"}
    ]
  end

  @impl true
  def mount(%{"store_slug" => slug}, _session, socket) do
    case OwnerAuth.owned_store(socket.assigns.current_owner, slug) do
      {:ok, store} ->
        {:ok,
         socket
         |> assign(
           store: store,
           active_tab: :products,
           page_title: "Productos · #{store.name}",
           editing: nil,
           form: nil,
           remove_photo: false,
           status_options: status_options()
         )
         |> assign(:products, Owner.list_products(store))
         |> allow_upload(:photo,
           accept: ~w(.jpg .jpeg .png .webp),
           max_entries: 1,
           max_file_size: 6_000_000,
           # Upload as soon as the file is picked: the Guardar button stays
           # disabled while an entry is in flight, so without auto_upload the
           # entry never starts and the form can never be submitted.
           auto_upload: true
         )}

      :error ->
        {:ok,
         socket
         |> put_flash(:error, gettext("Esa tienda no es tuya."))
         |> push_navigate(to: ~p"/admin")}
    end
  end

  @impl true
  def handle_event("new", _params, socket) do
    # Seed empty assoc lists so `<.inputs_for>` works on a fresh product (the
    # edit path already preloads them). Without this, the form has no
    # association to iterate and the "+ Agregar" controls render against `nil`.
    base = %Product{visible: true, status: "available", stock: 0, variants: [], pickup_slots: []}
    cs = Product.changeset(base, %{})
    {:noreply, assign(socket, editing: :new, remove_photo: false, form: to_form(cs, as: :product))}
  end

  def handle_event("edit", %{"id" => id}, socket) do
    product = Enum.find(socket.assigns.products, &(&1.id == id))

    if product do
      {:noreply,
       assign(socket, editing: product, remove_photo: false, form: to_form(Product.changeset(product, %{}), as: :product))}
    else
      {:noreply, socket}
    end
  end

  def handle_event("cancel", _params, socket), do: {:noreply, close_editor(socket)}

  def handle_event("remove-photo", _params, socket),
    do: {:noreply, assign(socket, remove_photo: true)}

  def handle_event("validate", %{"product" => params}, socket) do
    base =
      if socket.assigns.editing == :new,
        do: %Product{variants: [], pickup_slots: []},
        else: socket.assigns.editing

    cs =
      base
      |> Product.changeset(Map.put(params, "store_id", socket.assigns.store.id))
      |> Map.put(:action, :validate)

    {:noreply, assign(socket, form: to_form(cs, as: :product))}
  end

  def handle_event("cancel-upload", %{"ref" => ref}, socket),
    do: {:noreply, cancel_upload(socket, :photo, ref)}

  def handle_event("save", %{"product" => params}, socket) do
    params = apply_photo(socket, params)
    save_product(socket, socket.assigns.editing, params)
  end

  def handle_event("toggle-visible", %{"id" => id}, socket) do
    with product when not is_nil(product) <- Enum.find(socket.assigns.products, &(&1.id == id)),
         {:ok, _} <- Owner.update_product(socket.assigns.store, id, %{"visible" => !product.visible}) do
      {:noreply, reload(socket)}
    else
      _ -> {:noreply, put_flash(socket, :error, gettext("No se pudo actualizar."))}
    end
  end

  def handle_event("delete", %{"id" => id}, socket) do
    case Owner.delete_product(socket.assigns.store, id) do
      {:ok, _} -> {:noreply, socket |> put_flash(:info, gettext("Producto eliminado.")) |> reload()}
      _ -> {:noreply, put_flash(socket, :error, gettext("No se pudo eliminar."))}
    end
  end

  def handle_event("move", %{"id" => id, "dir" => dir}, socket) do
    direction = if dir == "up", do: :up, else: :down

    case Owner.move_product(socket.assigns.store, id, direction) do
      {:ok, _} -> {:noreply, reload(socket)}
      {:error, :noop} -> {:noreply, socket}
      {:error, :not_found} -> {:noreply, put_flash(socket, :error, gettext("Producto no encontrado."))}
    end
  end

  # ---- save helpers ----------------------------------------------------

  defp save_product(socket, :new, params) do
    case Owner.create_product(socket.assigns.store, params) do
      {:ok, _p} ->
        {:noreply, socket |> put_flash(:info, gettext("Producto creado.")) |> close_editor() |> reload()}

      {:error, :plan_limit} ->
        store = socket.assigns.store

        {:noreply,
         socket
         |> close_editor()
         |> put_flash(
           :error,
           gettext(
             "Tu plan %{tier} permite hasta %{limit} productos. Mejóralo en Métricas para agregar más.",
             tier: MyoningApi.Plans.label(store.tier),
             limit: MyoningApi.Plans.product_limit(store.tier)
           )
         )}

      {:error, %Ecto.Changeset{} = cs} ->
        {:noreply, assign(socket, form: to_form(cs, as: :product))}
    end
  end

  defp save_product(socket, %Product{id: id}, params) do
    case Owner.update_product(socket.assigns.store, id, params) do
      {:ok, _p} ->
        {:noreply, socket |> put_flash(:info, gettext("Producto actualizado.")) |> close_editor() |> reload()}

      {:error, %Ecto.Changeset{} = cs} ->
        {:noreply, assign(socket, form: to_form(cs, as: :product))}

      {:error, _} ->
        {:noreply, put_flash(socket, :error, gettext("No se pudo guardar."))}
    end
  end

  # Replace image_url from a freshly uploaded file, clear it if the owner asked
  # to remove the photo, otherwise leave it untouched (don't wipe an existing
  # photo on a plain text edit).
  defp apply_photo(socket, params) do
    uploaded = MyoningApiWeb.Uploads.consume(socket, :photo)

    cond do
      uploaded != [] -> Map.put(params, "image_url", List.first(uploaded))
      socket.assigns.remove_photo -> Map.put(params, "image_url", "")
      true -> params
    end
  end

  defp close_editor(socket), do: assign(socket, editing: nil, form: nil, remove_photo: false)
  defp reload(socket), do: assign(socket, :products, Owner.list_products(socket.assigns.store))

  defp editing_photo_url(%Product{image_url: u}) when is_binary(u) and u != "", do: u
  defp editing_photo_url(_), do: nil

  # ---- render ----------------------------------------------------------

  @impl true
  def render(assigns) do
    ~H"""
    <.admin_shell
      store={@store}
      active={:products}
      title={gettext("Productos")}
      subtitle={@store.name}
    >
      <:actions>
        <button
          type="button"
          phx-click="new"
          class="rounded-full bg-caramel px-3 py-1.5 text-sm font-semibold text-white transition hover:bg-caramel-dark"
        >
          + {gettext("Nuevo")}
        </button>
      </:actions>

      <.empty_state
        :if={@products == []}
        title={gettext("Sin productos todavía")}
        body={gettext("Agrega tu primer producto con su foto y precio.")}
      >
        <button
          type="button"
          phx-click="new"
          class="rounded-xl bg-caramel px-4 py-2 text-sm font-semibold text-white hover:bg-caramel-dark"
        >
          + {gettext("Nuevo producto")}
        </button>
      </.empty_state>

      <div :if={@products != []} class="space-y-3">
        <div
          :for={{p, p_idx} <- Enum.with_index(@products)}
          class={[
            "flex items-center gap-3 rounded-2xl border bg-white p-3",
            p.visible && "border-mo-border" || "border-dashed border-mo-border opacity-60"
          ]}
        >
          <div
            class="h-14 w-14 shrink-0 overflow-hidden rounded-xl bg-cream-soft"
            style={product_bg(p)}
          >
            <span
              :if={!has_image?(p)}
              class="flex h-full w-full items-center justify-center text-2xl"
            >
              {product_emoji(p.name)}
            </span>
          </div>

          <div class="min-w-0 flex-1">
            <p class="truncate text-sm font-semibold text-ink">{p.name}</p>
            <p class="font-display text-sm font-bold text-ink">{clp(p.price)}</p>
            <% badge = status_badge(p.status) %>
            <span
              :if={badge}
              class={["mt-0.5 inline-block rounded-full px-2 py-0.5 text-[10px] font-bold", elem(badge, 1)]}
            >
              {elem(badge, 0)}
            </span>
          </div>

          <div class="flex shrink-0 flex-col items-end gap-1">
            <button
              type="button"
              phx-click="toggle-visible"
              phx-value-id={p.id}
              class={[
                "rounded-full px-2 py-0.5 text-[11px] font-semibold",
                p.visible && "bg-success-bg text-success-ink" || "bg-cream-soft text-ink-muted"
              ]}
            >
              {if p.visible, do: gettext("Visible"), else: gettext("Oculto")}
            </button>
            <div class="flex items-center gap-1">
              <button
                :if={p_idx > 0}
                type="button"
                phx-click="move"
                phx-value-id={p.id}
                phx-value-dir="up"
                class="rounded-lg px-1.5 py-1 text-xs font-medium text-ink-soft hover:bg-cream-soft"
                aria-label={gettext("Subir")}
              >↑</button>
              <button
                :if={p_idx < length(@products) - 1}
                type="button"
                phx-click="move"
                phx-value-id={p.id}
                phx-value-dir="down"
                class="rounded-lg px-1.5 py-1 text-xs font-medium text-ink-soft hover:bg-cream-soft"
                aria-label={gettext("Bajar")}
              >↓</button>
              <button
                type="button"
                phx-click="edit"
                phx-value-id={p.id}
                class="rounded-lg px-2 py-1 text-xs font-medium text-caramel-dark hover:bg-caramel-soft"
              >
                {gettext("Editar")}
              </button>
              <button
                type="button"
                phx-click="delete"
                phx-value-id={p.id}
                data-confirm={gettext("¿Eliminar \"%{name}\"? No se puede deshacer.", name: p.name)}
                class="rounded-lg px-2 py-1 text-xs font-medium text-danger-ink hover:bg-danger-bg"
              >
                {gettext("Eliminar")}
              </button>
            </div>
          </div>
        </div>
      </div>

      <.product_editor
        :if={@editing}
        form={@form}
        editing={@editing}
        store={@store}
        uploads={@uploads}
        remove_photo={@remove_photo}
        status_options={@status_options}
      />
    </.admin_shell>
    """
  end

  attr :form, :any, required: true
  attr :editing, :any, required: true
  attr :store, :any, required: true
  attr :uploads, :any, required: true
  attr :remove_photo, :boolean, default: false
  attr :status_options, :list, required: true

  defp product_editor(assigns) do
    assigns =
      assign(assigns,
        title: if(assigns.editing == :new, do: gettext("Nuevo producto"), else: gettext("Editar producto")),
        current_photo: assigns.editing != :new && editing_photo_url(assigns.editing),
        variants_enabled: MyoningApi.Plans.variants?(assigns.store.tier)
      )

    ~H"""
    <div class="fixed inset-0 z-40 flex items-end justify-center sm:items-center" role="dialog">
      <div class="absolute inset-0 bg-ink/40" phx-click="cancel" aria-hidden="true"></div>

      <div class="relative max-h-[90vh] w-full max-w-lg overflow-y-auto rounded-t-3xl bg-cream p-5 shadow-xl sm:rounded-3xl">
        <div class="mb-4 flex items-center justify-between">
          <h2 class="font-display text-lg font-bold text-ink">{@title}</h2>
          <button type="button" phx-click="cancel" class="text-2xl leading-none text-ink-muted hover:text-ink">×</button>
        </div>

        <form phx-submit="save" phx-change="validate" class="space-y-4">
          <.input field={@form[:name]} label={gettext("Nombre")} required placeholder={gettext("Ej: Empanada de pino")} />

          <div class="grid grid-cols-2 gap-3">
            <.input field={@form[:price]} type="number" label={gettext("Precio (CLP)")} min="0" step="100" required />
            <.input field={@form[:stock]} type="number" label={gettext("Stock")} min="0" />
          </div>

          <.input field={@form[:status]} type="select" label={gettext("Estado")} options={@status_options} />
          <.input field={@form[:description]} type="textarea" label={gettext("Descripción")} rows="3" placeholder={gettext("Cuéntale al cliente qué es")} />

          <div>
            <span class="mb-1 block text-sm font-medium text-ink-soft">{gettext("Foto")}</span>

            <div :if={@current_photo && !@remove_photo} class="mb-2 flex items-center gap-3">
              <img src={@current_photo} class="h-16 w-16 rounded-xl object-cover" alt={gettext("Foto actual")} />
              <button type="button" phx-click="remove-photo" class="text-xs font-medium text-danger-ink hover:underline">
                {gettext("Quitar foto")}
              </button>
            </div>

            <div
              class="rounded-xl border border-dashed border-mo-border bg-white px-4 py-3 text-sm text-ink-soft"
              phx-drop-target={@uploads.photo.ref}
            >
              <.live_file_input upload={@uploads.photo} class="block w-full text-sm" />
              <p class="mt-1 text-xs text-ink-muted">{gettext("JPG, PNG o WebP · máx 6 MB")}</p>
            </div>

            <div :for={entry <- @uploads.photo.entries} class="mt-2 flex items-center gap-3">
              <.live_img_preview entry={entry} class="h-16 w-16 rounded-xl object-cover" />
              <div class="flex-1">
                <div class="h-1.5 w-full overflow-hidden rounded-full bg-cream-soft">
                  <div class="h-full bg-caramel" style={"width: #{entry.progress}%"}></div>
                </div>
              </div>
              <button type="button" phx-click="cancel-upload" phx-value-ref={entry.ref} class="text-xs text-ink-muted hover:text-ink">
                {gettext("Quitar")}
              </button>
            </div>

            <p :for={err <- upload_errors(@uploads.photo)} class="mt-1 text-xs text-danger-ink">
              {upload_error_to_string(err)}
            </p>
          </div>

          <%!-- Variants + pickup slots: a paid-tier feature (Gold/Diamond). --%>
          <div :if={@variants_enabled} class="space-y-6 border-t border-mo-border pt-4">
            <%!-- Variantes --%>
            <fieldset>
              <legend class="mb-1 block text-sm font-medium text-ink-soft">{gettext("Variantes")}</legend>
              <p class="mb-2 text-xs text-ink-muted">{gettext("Tamaños o presentaciones, cada una con su recargo.")}</p>

              <div class="space-y-3">
                <.inputs_for :let={vf} field={@form[:variants]}>
                  <div class="rounded-xl border border-mo-border bg-white p-3">
                    <input type="hidden" name="product[variants_sort][]" value={vf.index} />
                    <div class="grid grid-cols-2 gap-2">
                      <.input field={vf[:name]} label={gettext("Nombre")} placeholder={gettext("Ej: 12 porciones")} />
                      <.input field={vf[:price_delta]} type="number" step="100" label={gettext("Recargo (CLP)")} />
                    </div>
                    <div class="mt-2 flex items-center justify-between">
                      <.input field={vf[:in_stock]} type="checkbox" label={gettext("En stock")} />
                      <label class="cursor-pointer text-xs font-medium text-danger-ink hover:underline">
                        <input type="checkbox" name="product[variants_drop][]" value={vf.index} class="hidden" />
                        {gettext("Quitar")}
                      </label>
                    </div>
                  </div>
                </.inputs_for>
              </div>

              <label class="mt-2 inline-block cursor-pointer text-sm font-semibold text-caramel-dark hover:underline">
                <input type="checkbox" name="product[variants_sort][]" class="hidden" />
                {gettext("+ Agregar variante")}
              </label>
              <input type="hidden" name="product[variants_drop][]" />
            </fieldset>

            <%!-- Horarios de retiro --%>
            <fieldset>
              <legend class="mb-1 block text-sm font-medium text-ink-soft">{gettext("Horarios de retiro")}</legend>
              <p class="mb-2 text-xs text-ink-muted">{gettext("Cuándo puede pasar el cliente a retirar este producto.")}</p>

              <div class="space-y-3">
                <.inputs_for :let={sf} field={@form[:pickup_slots]}>
                  <div class="rounded-xl border border-mo-border bg-white p-3">
                    <input type="hidden" name="product[pickup_slots_sort][]" value={sf.index} />
                    <div class="grid grid-cols-2 gap-2">
                      <.input field={sf[:day_label]} label={gettext("Día")} placeholder={gettext("Ej: Sáb 14 jun")} />
                      <.input field={sf[:hours]} label={gettext("Horas")} placeholder="17:00–19:00" />
                    </div>
                    <div class="mt-2 flex items-center justify-between">
                      <.input field={sf[:available]} type="checkbox" label={gettext("Disponible")} />
                      <label class="cursor-pointer text-xs font-medium text-danger-ink hover:underline">
                        <input type="checkbox" name="product[pickup_slots_drop][]" value={sf.index} class="hidden" />
                        {gettext("Quitar")}
                      </label>
                    </div>
                  </div>
                </.inputs_for>
              </div>

              <label class="mt-2 inline-block cursor-pointer text-sm font-semibold text-caramel-dark hover:underline">
                <input type="checkbox" name="product[pickup_slots_sort][]" class="hidden" />
                {gettext("+ Agregar horario")}
              </label>
              <input type="hidden" name="product[pickup_slots_drop][]" />
            </fieldset>
          </div>

          <%!-- Silver: the feature is locked; point at the upgrade. --%>
          <p :if={!@variants_enabled} class="rounded-xl border border-dashed border-mo-border bg-cream-soft p-3 text-xs text-ink-muted">
            {gettext("Variantes y horarios de retiro están disponibles en los planes Gold y Diamond.")}
          </p>

          <.input field={@form[:visible]} type="checkbox" label={gettext("Visible en la tienda")} />

          <div class="flex gap-2 pt-1">
            <button type="button" phx-click="cancel" class="flex-1 rounded-xl border border-mo-border bg-white py-3 font-semibold text-ink-soft hover:bg-cream-soft">
              {gettext("Cancelar")}
            </button>
            <button
              type="submit"
              disabled={uploading?(@uploads.photo)}
              class="flex-1 rounded-xl bg-caramel py-3 font-semibold text-white shadow-sm hover:bg-caramel-dark disabled:cursor-wait disabled:opacity-50"
            >
              {gettext("Guardar")}
            </button>
          </div>
        </form>
      </div>
    </div>
    """
  end

  defp upload_error_to_string(:too_large), do: gettext("La imagen pesa más de 6 MB.")
  defp upload_error_to_string(:too_many_files), do: gettext("Solo una foto a la vez.")
  defp upload_error_to_string(:not_accepted), do: gettext("Formato no permitido (usa JPG, PNG o WebP).")
  defp upload_error_to_string(_), do: gettext("No pudimos subir esa imagen.")
end
