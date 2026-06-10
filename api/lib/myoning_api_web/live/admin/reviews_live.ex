defmodule MyoningApiWeb.Admin.ReviewsLive do
  @moduledoc """
  The store's reviews, owner-side. Lists every review newest-first and lets the
  owner reply to each (or clear a reply). The buyer storefront renders the
  reply under the review.
  """
  use MyoningApiWeb, :live_view

  import MyoningApiWeb.AdminComponents

  alias MyoningApi.Storefront
  alias MyoningApiWeb.OwnerAuth

  @impl true
  def mount(%{"store_slug" => slug}, _session, socket) do
    case OwnerAuth.owned_store(socket.assigns.current_owner, slug) do
      {:ok, store} ->
        {:ok,
         socket
         |> assign(
           store: store,
           active_tab: :reviews,
           page_title: gettext("Reseñas") <> " · " <> store.name
         )
         |> load_reviews()}

      :error ->
        {:ok,
         socket
         |> put_flash(:error, gettext("Esa tienda no es tuya."))
         |> push_navigate(to: ~p"/admin")}
    end
  end

  defp load_reviews(socket),
    do: assign(socket, :reviews, Storefront.list_reviews_for_store(socket.assigns.store))

  @impl true
  def handle_event("reply", %{"review_id" => id, "reply" => reply}, socket) do
    case Storefront.reply_review(socket.assigns.store, id, reply) do
      {:ok, _review} ->
        flash = if blank?(reply), do: gettext("Respuesta eliminada."), else: gettext("Respuesta guardada.")
        {:noreply, socket |> put_flash(:info, flash) |> load_reviews()}

      {:error, _} ->
        {:noreply, put_flash(socket, :error, gettext("No se pudo guardar la respuesta."))}
    end
  end

  defp blank?(nil), do: true
  defp blank?(s) when is_binary(s), do: String.trim(s) == ""

  @impl true
  def render(assigns) do
    ~H"""
    <.admin_shell store={@store} active={:reviews} title={gettext("Reseñas")} subtitle={@store.name}>
      <.empty_state
        :if={@reviews == []}
        title={gettext("Aún no hay reseñas")}
        body={gettext("Cuando un cliente reseñe tu tienda, aparecerá aquí y podrás responderle.")}
      />

      <div :if={@reviews != []} class="space-y-3">
        <div :for={r <- @reviews} class="rounded-2xl border border-mo-border bg-white p-4">
          <div class="flex items-center gap-2">
            <div class="flex h-9 w-9 items-center justify-center rounded-full bg-caramel-soft text-xs font-bold text-caramel-dark">
              {r.author_initials}
            </div>
            <div class="min-w-0 flex-1">
              <p class="text-sm font-semibold text-ink">{r.author_name}</p>
              <p class="text-xs text-ink-muted">{fmt_date(r.placed_at)}</p>
            </div>
            <span class="text-sm text-star">{stars(r.rating)}</span>
          </div>

          <p class="mt-3 text-sm text-ink-soft">{r.text}</p>

          <form phx-submit="reply" class="mt-3 space-y-2 border-t border-mo-border pt-3">
            <input type="hidden" name="review_id" value={r.id} />
            <label class="block text-xs font-medium text-ink-soft">{gettext("Tu respuesta")}</label>
            <textarea
              name="reply"
              rows="2"
              placeholder={gettext("Responde a este cliente…")}
              class="w-full rounded-xl border border-mo-border bg-white p-3 text-sm text-ink placeholder:text-ink-muted focus:border-caramel focus:outline-none"
            >{r.reply}</textarea>
            <div class="flex justify-end">
              <button
                type="submit"
                class="rounded-xl bg-caramel px-4 py-2 text-sm font-semibold text-white shadow-sm transition hover:bg-caramel-dark"
              >
                {gettext("Guardar respuesta")}
              </button>
            </div>
          </form>
        </div>
      </div>
    </.admin_shell>
    """
  end

  defp stars(n) when is_integer(n) and n >= 0 and n <= 5,
    do: String.duplicate("★", n) <> String.duplicate("☆", 5 - n)

  defp stars(_), do: "★★★★★"

  defp fmt_date(nil), do: ""
  defp fmt_date(dt), do: Calendar.strftime(dt, "%d-%m-%Y")
end
