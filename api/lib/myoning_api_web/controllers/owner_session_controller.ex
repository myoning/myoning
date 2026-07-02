defmodule MyoningApiWeb.OwnerSessionController do
  @moduledoc """
  Establishes (and tears down) the owner admin session. This is a *dead*
  controller on purpose: only a regular HTTP response can write the session
  cookie that the LiveView admin reads back via `OwnerAuth`.

  Two ways in:

    * **OTP** — `new` shows a phone form, `request_otp` sends the code through
      `MyoningApi.Auth`, `create` verifies the code and logs the owner in.
    * **Dev login (SOLO STG)** — `dev_login` logs you in as any demo store's
      owner without OTP. Guarded by `OwnerAuth.dev_login_enabled?/0`; 404s in
      production.
  """
  use MyoningApiWeb, :controller

  alias MyoningApi.{Auth, Repo, Storefront}
  alias MyoningApi.Auth.Owner
  alias MyoningApi.Storefront.Store
  alias MyoningApiWeb.OtpLimits
  alias MyoningApiWeb.OwnerAuth

  def new(conn, _params) do
    render_login(conn, phone: "")
  end

  def request_otp(conn, %{"phone" => phone}) do
    # Same layered spend caps as the JSON endpoint (per-IP, global, per-phone)
    # — the HTML form must not be a side door around the WhatsApp send budget.
    case OtpLimits.check(conn, phone) do
      {:deny, _retry_after} ->
        conn
        |> put_flash(:error, gettext("Demasiados intentos. Espera un momento e inténtalo de nuevo."))
        |> render_login(phone: phone)

      :ok ->
        send_code(conn, phone)
    end
  end

  defp send_code(conn, phone) do
    case Auth.request_otp(phone) do
      {:ok, :sent} ->
        render(conn, :verify, phone: phone, page_title: gettext("Código") <> " · myoning")

      {:error, :invalid_phone} ->
        conn
        |> put_flash(:error, gettext("Ingresa un número válido con código de país, ej: +56 9 1234 5678."))
        |> render_login(phone: phone)

      {:error, :rate_limited} ->
        conn
        |> put_flash(:info, gettext("Ya te enviamos un código hace un momento — escríbelo aquí."))
        |> render(:verify, phone: phone, page_title: gettext("Código") <> " · myoning")

      {:error, _other} ->
        conn
        |> put_flash(:error, gettext("No pudimos enviar el código. Intenta de nuevo en un momento."))
        |> render_login(phone: phone)
    end
  end

  def create(conn, %{"phone" => phone, "code" => code}) do
    case Auth.verify_otp(phone, code) do
      {:ok, %Owner{} = owner, _jwt} ->
        conn
        |> put_flash(:info, gettext("¡Hola de nuevo!"))
        |> OwnerAuth.log_in_owner(owner)

      {:error, _reason} ->
        conn
        |> put_flash(:error, gettext("Código incorrecto o expirado. Pídelo de nuevo si hace falta."))
        |> render(:verify, phone: phone, page_title: gettext("Código") <> " · myoning")
    end
  end

  @doc "SOLO STG: enter as a demo store's owner, no OTP. 404 unless enabled."
  def dev_login(conn, %{"store_slug" => slug}) do
    if OwnerAuth.dev_login_enabled?() do
      case ensure_demo_owner(slug) do
        {:ok, owner} ->
          conn
          |> put_flash(:info, gettext("Entraste como tienda demo (SOLO STG)."))
          |> OwnerAuth.log_in_owner(owner, to: ~p"/admin/#{slug}/products")

        :error ->
          conn
          |> put_flash(:error, gettext("No encontramos esa tienda demo."))
          |> redirect(to: ~p"/admin/login")
      end
    else
      not_found(conn)
    end
  end

  def delete(conn, _params) do
    conn
    |> put_flash(:info, gettext("Cerraste sesión."))
    |> OwnerAuth.log_out_owner()
  end

  # --- Legacy redirects: old Spanish admin URLs → English (renamed 2026-05-25).
  # Keep old bookmarks/tabs from 404ing; safe to drop after the prod cutover.
  def legacy_login(conn, _params), do: redirect(conn, to: ~p"/admin/login")
  def legacy_new(conn, _params), do: redirect(conn, to: ~p"/admin/new")
  def legacy_orders(conn, %{"store_slug" => s}), do: redirect(conn, to: ~p"/admin/#{s}/orders")
  def legacy_products(conn, %{"store_slug" => s}), do: redirect(conn, to: ~p"/admin/#{s}/products")
  def legacy_metrics(conn, %{"store_slug" => s}), do: redirect(conn, to: ~p"/admin/#{s}/metrics")
  def legacy_settings(conn, %{"store_slug" => s}), do: redirect(conn, to: ~p"/admin/#{s}/settings")

  # ---- helpers ---------------------------------------------------------

  defp render_login(conn, opts) do
    render(conn, :new,
      phone: Keyword.get(opts, :phone, ""),
      dev_enabled: OwnerAuth.dev_login_enabled?(),
      demo_stores: demo_stores(),
      page_title: "Entrar · myoning"
    )
  end

  defp demo_stores do
    if OwnerAuth.dev_login_enabled?(), do: Storefront.list_stores(), else: []
  end

  # Find the store's owner, creating a deterministic demo owner the first time
  # so showcase stores (which have no real owner) can be entered.
  defp ensure_demo_owner(slug) do
    case Repo.get_by(Store, slug: slug) do
      nil ->
        :error

      %Store{owner_id: nil} = store ->
        owner = find_or_create_demo_owner(store)
        store |> Ecto.Changeset.change(owner_id: owner.id) |> Repo.update!()
        {:ok, owner}

      %Store{owner_id: owner_id} ->
        {:ok, Repo.get!(Owner, owner_id)}
    end
  end

  defp find_or_create_demo_owner(%Store{} = store) do
    phone = demo_phone(store)

    case Repo.get_by(Owner, phone_e164: phone) do
      nil ->
        %Owner{}
        |> Owner.changeset(%{phone_e164: phone, display_name: store.name})
        |> Repo.insert!()

      owner ->
        owner
    end
  end

  # A valid, store-stable fake number: "+569" + 8 digits derived from the id.
  defp demo_phone(%Store{id: id}) do
    digits = :erlang.phash2(id, 90_000_000) + 10_000_000
    "+569" <> Integer.to_string(digits)
  end

  defp not_found(conn) do
    conn
    |> put_status(:not_found)
    |> text("Not found")
  end
end
