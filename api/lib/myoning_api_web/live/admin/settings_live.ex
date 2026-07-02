defmodule MyoningApiWeb.Admin.SettingsLive do
  @moduledoc "Edit the store's public profile (name, description, hours, contact)."
  use MyoningApiWeb, :live_view

  import MyoningApiWeb.AdminComponents

  alias MyoningApi.Owner
  alias MyoningApi.Storefront.Store
  alias MyoningApiWeb.OwnerAuth

  @days ~w(Lunes Martes Miércoles Jueves Viernes Sábado Domingo)

  @impl true
  def mount(%{"store_slug" => slug}, _session, socket) do
    case OwnerAuth.owned_store(socket.assigns.current_owner, slug) do
      {:ok, store} ->
        {:ok,
         socket
         |> assign(
           store: store,
           active_tab: :settings,
           days: @days,
           remove_photo: false,
           editing_link: false,
           page_title: gettext("Ajustes") <> " · " <> store.name
         )
         |> assign_form(Store.owner_changeset(store, %{}))
         |> allow_upload(:photo,
           accept: ~w(.jpg .jpeg .png .webp),
           max_entries: 1,
           max_file_size: 6_000_000,
           # Same deadlock fix as ProductsLive: Guardar is disabled while an
           # entry is in flight, so uploads must start on file pick.
           auto_upload: true
         )}

      :error ->
        {:ok, socket |> put_flash(:error, gettext("Esa tienda no es tuya.")) |> push_navigate(to: ~p"/admin")}
    end
  end

  @impl true
  def handle_event("validate", %{"store" => params}, socket) do
    cs =
      socket.assigns.store
      |> Store.owner_changeset(clean(params))
      |> Map.put(:action, :validate)

    {:noreply, assign_form(socket, cs)}
  end

  def handle_event("save", %{"store" => params}, socket) do
    attrs = apply_photo(socket, clean(params))

    case Owner.update_store(socket.assigns.store, attrs) do
      {:ok, store} ->
        {:noreply,
         socket
         |> assign(store: store, remove_photo: false)
         |> assign_form(Store.owner_changeset(store, %{}))
         |> put_flash(:info, gettext("Guardamos los cambios."))}

      {:error, %Ecto.Changeset{} = cs} ->
        {:noreply, socket |> assign_form(cs) |> put_flash(:error, gettext("Revisa los campos marcados."))}
    end
  end

  def handle_event("remove-photo", _params, socket), do: {:noreply, assign(socket, remove_photo: true)}

  def handle_event("cancel-upload", %{"ref" => ref}, socket),
    do: {:noreply, cancel_upload(socket, :photo, ref)}

  def handle_event("toggle-paused", _params, socket) do
    store = socket.assigns.store

    case Owner.set_paused(store, !store.is_paused) do
      {:ok, updated} ->
        flash =
          if updated.is_paused,
            do: gettext("Tienda en pausa: ya no aparece en la vitrina ni recibe pedidos."),
            else: gettext("Tienda reactivada. ¡De vuelta a la vitrina!")

        {:noreply, socket |> assign(store: updated) |> put_flash(:info, flash)}

      _ ->
        {:noreply, put_flash(socket, :error, gettext("No se pudo guardar."))}
    end
  end

  def handle_event("edit-link", _params, socket),
    do: {:noreply, assign(socket, editing_link: !socket.assigns.editing_link)}

  def handle_event("save-link", %{"new_slug" => new}, socket), do: do_change_slug(socket, new)

  def handle_event("revert-link", _params, socket),
    do: do_change_slug(socket, socket.assigns.store.former_slug)

  defp do_change_slug(socket, new_slug) do
    case Owner.change_slug(socket.assigns.store, new_slug) do
      {:ok, store} ->
        {:noreply,
         socket
         |> put_flash(:info, gettext("Tu link ahora es myoning.com/%{slug}", slug: store.slug))
         |> push_navigate(to: ~p"/admin/#{store.slug}/settings")}

      {:error, reason} ->
        {:noreply, put_flash(socket, :error, slug_error(reason))}
    end
  end

  defp slug_error(:unchanged), do: gettext("Ese ya es tu link.")

  defp slug_error(:invalid),
    do: gettext("Link inválido: usa minúsculas, números y guiones (algunos nombres están reservados).")

  defp slug_error(:taken), do: gettext("Ese link ya está en uso. Prueba otro.")

  defp slug_error(:cooldown),
    do: gettext("Para un link nuevo debes esperar 30 días desde tu último cambio. (Sí puedes volver a tu link anterior.)")

  defp assign_form(socket, %Ecto.Changeset{} = cs), do: assign(socket, form: to_form(cs, as: :store))

  # Set image_url from a freshly uploaded file, clear it if the owner removed
  # the photo, otherwise leave the existing one untouched.
  defp apply_photo(socket, params) do
    case MyoningApiWeb.Uploads.consume(socket, :photo) do
      [url | _] -> Map.put(params, "image_url", url)
      [] -> if socket.assigns.remove_photo, do: Map.put(params, "image_url", ""), else: params
    end
  end

  # Arrays: when every day box is unchecked the key is absent, so default it to
  # [] (clears the field). Tags come in as a comma-separated string.
  defp clean(params) do
    params
    |> Map.put_new("opening_days", [])
    |> Map.update("tags", [], &to_tags/1)
  end

  defp to_tags(str) when is_binary(str),
    do: str |> String.split(",") |> Enum.map(&String.trim/1) |> Enum.reject(&(&1 == ""))

  defp to_tags(list) when is_list(list), do: list
  defp to_tags(_), do: []

  defp listy(v) when is_list(v), do: v
  defp listy(_), do: []

  @impl true
  def render(assigns) do
    ~H"""
    <.admin_shell store={@store} active={:settings} title={gettext("Ajustes")} subtitle={@store.name}>
      <div class="mb-4 rounded-2xl border border-mo-border bg-white p-4">
        <div class="flex items-center justify-between">
          <p class="text-xs font-medium text-ink-muted">{gettext("Tu link")}</p>
          <button type="button" phx-click="edit-link" class="text-xs font-medium text-caramel-dark hover:underline">
            {if @editing_link, do: gettext("Cancelar"), else: gettext("Cambiar")}
          </button>
        </div>

        <p :if={!@editing_link} class="font-display font-bold text-ink">myoning.com/{@store.slug}</p>

        <form :if={@editing_link} phx-submit="save-link" class="mt-2">
          <div class="flex gap-2">
            <div class="flex min-w-0 flex-1 items-center rounded-xl border border-mo-border bg-white px-3">
              <span class="shrink-0 text-sm text-ink-muted">myoning.com/</span>
              <input
                type="text"
                name="new_slug"
                value={@store.slug}
                placeholder={gettext("mi-tienda")}
                autocomplete="off"
                class="min-w-0 flex-1 bg-transparent py-2 text-sm text-ink focus:outline-none"
              />
            </div>
            <button type="submit" class="shrink-0 rounded-xl bg-caramel px-4 text-sm font-semibold text-white hover:bg-caramel-dark">
              {gettext("Guardar")}
            </button>
          </div>
          <p class="mt-1 text-xs text-ink-muted">
            {gettext("Puedes volver a un link anterior cuando quieras; para uno totalmente nuevo, 30 días entre cambios.")}
          </p>
        </form>

        <div :if={Store.former_active?(@store)} class="mt-2 rounded-lg bg-cream-soft px-3 py-2 text-xs text-ink-soft">
          {gettext("Tu link anterior")} <span class="font-semibold">/{@store.former_slug}</span>
          {gettext("redirige aquí por")} {countdown_text(@store.former_slug_until)}.
          <button type="button" phx-click="revert-link" class="ml-1 font-semibold text-caramel-dark hover:underline">
            {gettext("Volver a")} /{@store.former_slug}
          </button>
        </div>
      </div>

      <form phx-submit="save" phx-change="validate" class="space-y-4">
        <div>
          <span class="mb-1 block text-sm font-medium text-ink-soft">{gettext("Foto de la tienda")}</span>
          <div :if={@store.image_url not in [nil, ""] and !@remove_photo} class="mb-2 flex items-center gap-3">
            <img src={@store.image_url} class="h-16 w-16 rounded-2xl object-cover" alt={gettext("Foto de la tienda")} />
            <button type="button" phx-click="remove-photo" class="text-xs font-medium text-danger-ink hover:underline">
              {gettext("Quitar foto")}
            </button>
          </div>
          <div class="rounded-xl border border-dashed border-mo-border bg-white px-4 py-3" phx-drop-target={@uploads.photo.ref}>
            <.live_file_input upload={@uploads.photo} class="block w-full text-sm" />
            <p class="mt-1 text-xs text-ink-muted">{gettext("Se muestra como tu logo. JPG, PNG o WebP · máx 6 MB")}</p>
          </div>
          <div :for={entry <- @uploads.photo.entries} class="mt-2 flex items-center gap-3">
            <.live_img_preview entry={entry} class="h-16 w-16 rounded-2xl object-cover" />
            <div class="flex-1">
              <div class="h-1.5 w-full overflow-hidden rounded-full bg-cream-soft">
                <div class="h-full bg-caramel" style={"width: #{entry.progress}%"}></div>
              </div>
            </div>
            <button type="button" phx-click="cancel-upload" phx-value-ref={entry.ref} class="text-xs text-ink-muted hover:text-ink">
              {gettext("Quitar")}
            </button>
          </div>
          <p :for={_err <- upload_errors(@uploads.photo)} class="mt-1 text-xs text-danger-ink">
            {gettext("No pudimos subir esa imagen (usa JPG, PNG o WebP, máx 6 MB).")}
          </p>
        </div>

        <.input field={@form[:name]} label={gettext("Nombre de la tienda")} required />
        <.input field={@form[:description]} type="textarea" label={gettext("Descripción corta")} rows="2" hint={gettext("Lo que aparece bajo el nombre.")} />
        <.input field={@form[:category]} label={gettext("Categoría")} placeholder={gettext("Ej: Panadería, Velas, Sushi")} />

        <div class="grid grid-cols-2 gap-3">
          <.input field={@form[:city]} label={gettext("Comuna")} placeholder={gettext("Ej: Providencia")} />
          <.input field={@form[:building]} label={gettext("Edificio / sector")} placeholder={gettext("Ej: Torre A")} />
        </div>

        <.input field={@form[:whatsapp_phone]} type="tel" label={gettext("WhatsApp para pedidos")} placeholder="+56 9 1234 5678" hint={gettext("A este número llegan los pedidos.")} />

        <div>
          <span class="mb-1 block text-sm font-medium text-ink-soft">{gettext("Días de atención")}</span>
          <div class="flex flex-wrap gap-2">
            <label :for={day <- @days} class="cursor-pointer">
              <input
                type="checkbox"
                name="store[opening_days][]"
                value={day}
                checked={day in listy(@form[:opening_days].value)}
                class="peer sr-only"
              />
              <span class="block rounded-full border border-mo-border bg-white px-3 py-1.5 text-sm text-ink-soft peer-checked:border-caramel peer-checked:bg-caramel-soft peer-checked:text-caramel-dark">
                {day}
              </span>
            </label>
          </div>
        </div>

        <.input field={@form[:pickup_hours]} label={gettext("Horario de retiro")} placeholder="Ej: 17:00–19:00" />
        <.input
          type="text"
          name="store[tags]"
          value={Enum.join(listy(@form[:tags].value), ", ")}
          label={gettext("Etiquetas")}
          hint={gettext("Separadas por coma. Ej: singluten, vegana")}
        />
        <.input field={@form[:policy]} type="textarea" label={gettext("Política de pedidos")} rows="2" placeholder={gettext("Ej: Encargos con 24h de anticipación.")} />
        <.input field={@form[:bio]} type="textarea" label={gettext("Sobre ti")} rows="3" />

        <button
          type="submit"
          disabled={uploading?(@uploads.photo)}
          class="w-full rounded-xl bg-caramel py-3 font-semibold text-white shadow-sm hover:bg-caramel-dark disabled:cursor-wait disabled:opacity-50"
        >
          {gettext("Guardar cambios")}
        </button>
      </form>

      <%!-- Pause / reactivate — outside the profile form on purpose. --%>
      <div class="mt-6 rounded-2xl border border-mo-border bg-white p-4">
        <p class="text-xs font-medium text-ink-muted">{gettext("Pausa")}</p>
        <p :if={!@store.is_paused} class="mt-1 text-sm text-ink-soft">
          {gettext("Tu tienda está activa: aparece en la vitrina y recibe pedidos.")}
        </p>
        <p :if={@store.is_paused} class="mt-1 text-sm font-medium text-warn-ink">
          ⏸ {gettext("Tu tienda está en pausa: no aparece en la vitrina y no recibe pedidos. Tu link sigue mostrando el catálogo.")}
        </p>
        <button
          :if={!@store.is_paused}
          type="button"
          phx-click="toggle-paused"
          data-confirm={gettext("¿Pausar tu tienda? Dejará de aparecer en la vitrina y no recibirá pedidos hasta que la reactives.")}
          class="mt-3 rounded-xl border border-mo-border px-4 py-2 text-sm font-semibold text-ink-soft transition hover:border-warn-ink hover:text-warn-ink"
        >
          {gettext("Pausar tienda")}
        </button>
        <button
          :if={@store.is_paused}
          type="button"
          phx-click="toggle-paused"
          class="mt-3 rounded-xl bg-caramel px-4 py-2 text-sm font-semibold text-white transition hover:bg-caramel-dark"
        >
          {gettext("Reactivar tienda")}
        </button>
      </div>
    </.admin_shell>
    """
  end
end
