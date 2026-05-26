defmodule MyoningApiWeb.OwnerSessionHTML do
  @moduledoc "Login screens for the owner admin (phone OTP + SOLO-STG dev login)."
  use MyoningApiWeb, :html

  @doc "Phone entry + (staging) the demo-store shortcut."
  attr :phone, :string, default: ""
  attr :dev_enabled, :boolean, default: false
  attr :demo_stores, :list, default: []
  attr :flash, :map, default: %{}

  def new(assigns) do
    ~H"""
    <.auth_frame flash={@flash} title={gettext("Entra a tu tienda")} subtitle={gettext("Te enviamos un código por WhatsApp.")}>
      <form action={~p"/admin/login"} method="post" class="space-y-3">
        <input type="hidden" name="_csrf_token" value={get_csrf_token()} />
        <label class="block">
          <span class="mb-1 block text-sm font-medium text-ink-soft">{gettext("Tu número de WhatsApp")}</span>
          <input
            type="tel"
            name="phone"
            value={@phone}
            inputmode="tel"
            autocomplete="tel"
            placeholder="+56 9 1234 5678"
            required
            class="w-full rounded-xl border border-mo-border bg-white px-4 py-3 text-ink placeholder:text-ink-muted focus:border-caramel focus:outline-none"
          />
        </label>
        <button
          type="submit"
          class="w-full rounded-xl bg-caramel px-5 py-3 font-semibold text-white shadow-sm transition hover:bg-caramel-dark"
        >
          {gettext("Enviar código")}
        </button>
      </form>

      <div :if={@dev_enabled} class="mt-8">
        <div class="mb-3 flex items-center gap-2">
          <span class="rounded-full bg-warn-bg px-2 py-0.5 text-xs font-bold text-warn-ink">SOLO STG</span>
          <span class="text-xs text-ink-muted">{gettext("Entrar como tienda demo (sin código)")}</span>
        </div>
        <div class="grid grid-cols-1 gap-2">
          <form :for={s <- @demo_stores} action={~p"/admin/dev-login"} method="post">
            <input type="hidden" name="_csrf_token" value={get_csrf_token()} />
            <input type="hidden" name="store_slug" value={s.slug} />
            <button
              type="submit"
              class="flex w-full items-center gap-3 rounded-xl border border-mo-border bg-white px-3 py-2.5 text-left transition hover:border-caramel"
            >
              <span class="flex h-9 w-9 shrink-0 items-center justify-center rounded-full bg-caramel-soft text-sm font-bold text-caramel-dark">
                {initials(s.name)}
              </span>
              <span class="min-w-0 flex-1">
                <span class="block truncate text-sm font-semibold text-ink">{s.name}</span>
                <span class="block truncate text-xs text-ink-muted">/{s.slug}</span>
              </span>
              <span class="text-ink-muted">→</span>
            </button>
          </form>
        </div>
      </div>
    </.auth_frame>
    """
  end

  @doc "Code entry after a code was sent."
  attr :phone, :string, required: true
  attr :flash, :map, default: %{}

  def verify(assigns) do
    ~H"""
    <.auth_frame flash={@flash} title={gettext("Revisa tu WhatsApp")} subtitle={gettext("Enviamos un código a %{phone}.", phone: @phone)}>
      <form action={~p"/admin/session"} method="post" class="space-y-3">
        <input type="hidden" name="_csrf_token" value={get_csrf_token()} />
        <input type="hidden" name="phone" value={@phone} />
        <label class="block">
          <span class="mb-1 block text-sm font-medium text-ink-soft">{gettext("Código de 6 dígitos")}</span>
          <input
            type="text"
            name="code"
            inputmode="numeric"
            autocomplete="one-time-code"
            pattern="[0-9]*"
            maxlength="6"
            placeholder="••••••"
            required
            autofocus
            class="w-full rounded-xl border border-mo-border bg-white px-4 py-3 text-center text-2xl font-bold tracking-[0.4em] text-ink placeholder:text-ink-muted focus:border-caramel focus:outline-none"
          />
        </label>
        <button
          type="submit"
          class="w-full rounded-xl bg-caramel px-5 py-3 font-semibold text-white shadow-sm transition hover:bg-caramel-dark"
        >
          {gettext("Entrar")}
        </button>
      </form>
      <.link navigate={~p"/admin/login"} class="mt-4 block text-center text-sm text-ink-soft hover:text-ink">
        ← {gettext("Usar otro número")}
      </.link>
    </.auth_frame>
    """
  end

  # Shared centered card with the wordmark + flash.
  attr :title, :string, required: true
  attr :subtitle, :string, default: nil
  attr :flash, :map, default: %{}
  slot :inner_block, required: true

  defp auth_frame(assigns) do
    ~H"""
    <div class="mx-auto flex min-h-full w-full max-w-md flex-col justify-center px-5 py-10">
      <.link navigate={~p"/stores"} class="mb-8 block text-center font-display text-2xl font-bold text-ink">
        myoning
      </.link>

      <div :if={Phoenix.Flash.get(@flash, :error)} class="mb-4 rounded-xl bg-danger-bg px-4 py-3 text-sm text-danger-ink">
        {Phoenix.Flash.get(@flash, :error)}
      </div>
      <div :if={Phoenix.Flash.get(@flash, :info)} class="mb-4 rounded-xl bg-caramel-soft px-4 py-3 text-sm text-caramel-dark">
        {Phoenix.Flash.get(@flash, :info)}
      </div>

      <div class="rounded-2xl border border-mo-border bg-white p-6 shadow-sm">
        <h1 class="font-display text-xl font-bold text-ink">{@title}</h1>
        <p :if={@subtitle} class="mt-1 text-sm text-ink-soft">{@subtitle}</p>
        <div class="mt-5">{render_slot(@inner_block)}</div>
      </div>
    </div>
    """
  end
end
