defmodule MyoningApiWeb.AdminComponents do
  @moduledoc """
  Mobile-first chrome + form helpers for the owner admin. Imported by the
  admin LiveViews. Styling reuses the same Tailwind tokens as the buyer side
  (cream / ink / caramel / mo-border) so the admin feels like one app.
  """
  use MyoningApiWeb, :html

  @doc """
  Page wrapper: sticky top bar + content + (per-store) bottom nav.

  Pass `store` so the nav renders and tabs link correctly; `active` is the
  current tab (`:orders | :products | :metrics | :settings`).
  """
  attr :store, :any, default: nil
  attr :active, :atom, default: nil
  attr :title, :string, default: nil
  attr :subtitle, :string, default: nil
  attr :back, :string, default: nil
  slot :actions
  slot :inner_block, required: true

  def admin_shell(assigns) do
    ~H"""
    <div class="min-h-full bg-cream pb-24">
      <header class="sticky top-0 z-30 border-b border-mo-border bg-cream/95 backdrop-blur">
        <div class="mx-auto flex max-w-2xl items-center gap-3 px-4 py-3">
          <.link
            :if={@back}
            navigate={@back}
            class="-ml-1 flex h-8 w-8 items-center justify-center rounded-full text-ink-soft transition hover:bg-white hover:text-ink"
          >
            ←
          </.link>
          <div class="min-w-0 flex-1">
            <p :if={@subtitle} class="truncate text-xs text-ink-muted">{@subtitle}</p>
            <h1 class="truncate font-display text-lg font-bold text-ink">{@title}</h1>
          </div>
          {render_slot(@actions)}
        </div>
      </header>

      <main class="mx-auto max-w-2xl px-4 py-4">
        {render_slot(@inner_block)}
      </main>

      <.admin_nav :if={@store} store={@store} active={@active} />
    </div>
    """
  end

  @doc "Fixed bottom tab bar, scoped to one store."
  attr :store, :any, required: true
  attr :active, :atom, default: nil

  def admin_nav(assigns) do
    ~H"""
    <nav class="fixed inset-x-0 bottom-0 z-30 border-t border-mo-border bg-white/95 backdrop-blur">
      <div class="mx-auto grid max-w-2xl grid-cols-5">
        <.nav_tab href={~p"/admin/#{@store.slug}/orders"} active={@active == :orders} label={gettext("Pedidos")}>
          <path d="M9 5H7a2 2 0 00-2 2v12a2 2 0 002 2h10a2 2 0 002-2V7a2 2 0 00-2-2h-2M9 5a2 2 0 002 2h2a2 2 0 002-2M9 5a2 2 0 012-2h2a2 2 0 012 2m-6 9l2 2 4-4" />
        </.nav_tab>
        <.nav_tab href={~p"/admin/#{@store.slug}/products"} active={@active == :products} label={gettext("Productos")}>
          <path d="M20 7l-8-4-8 4m16 0l-8 4m8-4v10l-8 4m0-10L4 7m8 4v10M4 7v10l8 4" />
        </.nav_tab>
        <.nav_tab href={~p"/admin/#{@store.slug}/reviews"} active={@active == :reviews} label={gettext("Reseñas")}>
          <path d="M11.48 3.499a.562.562 0 011.04 0l2.125 5.111a.563.563 0 00.475.345l5.518.442c.499.04.701.663.321.988l-4.204 3.602a.563.563 0 00-.182.557l1.285 5.385a.562.562 0 01-.84.61l-4.725-2.885a.563.563 0 00-.586 0L6.982 20.54a.562.562 0 01-.84-.61l1.285-5.386a.563.563 0 00-.182-.557l-4.204-3.602a.563.563 0 01.321-.988l5.518-.442a.563.563 0 00.475-.345L11.48 3.5z" />
        </.nav_tab>
        <.nav_tab href={~p"/admin/#{@store.slug}/metrics"} active={@active == :metrics} label={gettext("Métricas")}>
          <path d="M3 13.125C3 12.504 3.504 12 4.125 12h2.25c.621 0 1.125.504 1.125 1.125v6.75C7.5 20.496 6.996 21 6.375 21h-2.25A1.125 1.125 0 013 19.875v-6.75zM9.75 8.625c0-.621.504-1.125 1.125-1.125h2.25c.621 0 1.125.504 1.125 1.125v11.25c0 .621-.504 1.125-1.125 1.125h-2.25a1.125 1.125 0 01-1.125-1.125V8.625zM16.5 4.125c0-.621.504-1.125 1.125-1.125h2.25C20.496 3 21 3.504 21 4.125v15.75c0 .621-.504 1.125-1.125 1.125h-2.25a1.125 1.125 0 01-1.125-1.125V4.125z" />
        </.nav_tab>
        <.nav_tab href={~p"/admin/#{@store.slug}/settings"} active={@active == :settings} label={gettext("Ajustes")}>
          <path d="M10.5 6h9.75M10.5 6a1.5 1.5 0 11-3 0m3 0a1.5 1.5 0 10-3 0M3.75 6H7.5m3 12h9.75m-9.75 0a1.5 1.5 0 01-3 0m3 0a1.5 1.5 0 00-3 0m-3.75 0H7.5m9-6h3.75m-3.75 0a1.5 1.5 0 01-3 0m3 0a1.5 1.5 0 00-3 0m-9.75 0h9.75" />
        </.nav_tab>
      </div>
    </nav>
    """
  end

  attr :href, :string, required: true
  attr :active, :boolean, default: false
  attr :label, :string, required: true
  slot :inner_block, required: true

  defp nav_tab(assigns) do
    ~H"""
    <.link
      navigate={@href}
      class={[
        "flex flex-col items-center gap-0.5 py-2 text-[11px] font-medium transition",
        @active && "text-caramel-dark" || "text-ink-muted hover:text-ink-soft"
      ]}
    >
      <svg class="h-6 w-6" fill="none" viewBox="0 0 24 24" stroke-width="1.6" stroke="currentColor">
        {render_slot(@inner_block)}
      </svg>
      {@label}
    </.link>
    """
  end

  @doc """
  True while any entry of a LiveView upload is still in flight. Submit
  buttons disable on this: `consume_uploaded_entries` only returns DONE
  entries, so saving mid-upload would silently drop the photo.
  """
  def uploading?(upload), do: Enum.any?(upload.entries, &(!&1.done?))

  @doc "Small empty-state block."
  attr :title, :string, required: true
  attr :body, :string, default: nil
  slot :inner_block

  def empty_state(assigns) do
    ~H"""
    <div class="rounded-2xl border border-dashed border-mo-border bg-white/60 px-6 py-12 text-center">
      <p class="font-display text-base font-bold text-ink">{@title}</p>
      <p :if={@body} class="mx-auto mt-1 max-w-xs text-sm text-ink-soft">{@body}</p>
      <div :if={@inner_block != []} class="mt-4">{render_slot(@inner_block)}</div>
    </div>
    """
  end

  # ---- form fields -----------------------------------------------------

  @doc "A labelled input bound to a form field. Supports text/number/tel/textarea/select/checkbox."
  attr :field, Phoenix.HTML.FormField, default: nil
  attr :id, :any, default: nil
  attr :name, :any, default: nil
  attr :value, :any, default: nil
  attr :type, :string, default: "text"
  attr :label, :string, default: nil
  attr :hint, :string, default: nil
  attr :options, :list, default: []
  attr :prompt, :string, default: nil
  attr :errors, :list, default: []

  attr :rest, :global,
    include: ~w(placeholder min max step rows required autocomplete inputmode pattern maxlength disabled)

  def input(%{field: %Phoenix.HTML.FormField{} = field} = assigns) do
    assigns
    |> assign(:field, nil)
    |> assign(:id, assigns.id || field.id)
    |> assign(:name, field.name)
    |> assign(:value, field.value)
    |> assign(:errors, Enum.map(field.errors, &translate_error/1))
    |> input()
  end

  def input(%{type: "textarea"} = assigns) do
    ~H"""
    <div>
      <label :if={@label} class="mb-1 block text-sm font-medium text-ink-soft">{@label}</label>
      <textarea id={@id} name={@name} class={input_class(@errors)} {@rest}>{Phoenix.HTML.Form.normalize_value("textarea", @value)}</textarea>
      <.field_meta hint={@hint} errors={@errors} />
    </div>
    """
  end

  def input(%{type: "select"} = assigns) do
    ~H"""
    <div>
      <label :if={@label} class="mb-1 block text-sm font-medium text-ink-soft">{@label}</label>
      <select id={@id} name={@name} class={input_class(@errors)} {@rest}>
        <option :if={@prompt} value="">{@prompt}</option>
        {Phoenix.HTML.Form.options_for_select(@options, @value)}
      </select>
      <.field_meta hint={@hint} errors={@errors} />
    </div>
    """
  end

  def input(%{type: "checkbox"} = assigns) do
    assigns = assign_new(assigns, :checked, fn -> Phoenix.HTML.Form.normalize_value("checkbox", assigns[:value]) end)

    ~H"""
    <label class="flex items-center gap-3 py-1">
      <input type="hidden" name={@name} value="false" />
      <input
        type="checkbox"
        id={@id}
        name={@name}
        value="true"
        checked={@checked}
        class="h-5 w-5 rounded border-mo-border text-caramel focus:ring-caramel"
        {@rest}
      />
      <span class="text-sm font-medium text-ink">{@label}</span>
    </label>
    """
  end

  def input(assigns) do
    ~H"""
    <div>
      <label :if={@label} class="mb-1 block text-sm font-medium text-ink-soft">{@label}</label>
      <input
        type={@type}
        id={@id}
        name={@name}
        value={Phoenix.HTML.Form.normalize_value(@type, @value)}
        class={input_class(@errors)}
        {@rest}
      />
      <.field_meta hint={@hint} errors={@errors} />
    </div>
    """
  end

  attr :hint, :string, default: nil
  attr :errors, :list, default: []

  defp field_meta(assigns) do
    ~H"""
    <p :for={msg <- @errors} class="mt-1 text-xs text-danger-ink">{msg}</p>
    <p :if={@hint && @errors == []} class="mt-1 text-xs text-ink-muted">{@hint}</p>
    """
  end

  defp input_class([]),
    do:
      "w-full rounded-xl border border-mo-border bg-white px-4 py-3 text-ink placeholder:text-ink-muted focus:border-caramel focus:outline-none"

  defp input_class(_errors),
    do:
      "w-full rounded-xl border border-danger-ink/50 bg-white px-4 py-3 text-ink placeholder:text-ink-muted focus:border-danger-ink focus:outline-none"

  # Ecto error messages live in the "errors" Gettext domain (msgids are the
  # English defaults; Spanish/other translations are in priv/gettext/<locale>/
  # LC_MESSAGES/errors.po). This is the standard Phoenix translate_error.
  defp translate_error({msg, opts}) do
    if count = opts[:count] do
      Gettext.dngettext(MyoningApiWeb.Gettext, "errors", msg, msg, count, opts)
    else
      Gettext.dgettext(MyoningApiWeb.Gettext, "errors", msg, opts)
    end
  end
end
