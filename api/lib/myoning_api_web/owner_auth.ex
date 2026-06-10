defmodule MyoningApiWeb.OwnerAuth do
  @moduledoc """
  Session-based authentication for the **owner admin** (LiveView).

  The JSON API (the legacy Flutter app) authenticates with a Bearer JWT via
  `MyoningApiWeb.Plugs.Authenticate`. The LiveView admin can't read an
  `Authorization` header — a browser navigating to `/admin` only carries the
  signed session cookie — so here we keep the owner id in that cookie instead.

  Because a LiveView can never *write* the session cookie (it's set during the
  dead HTTP request, around the socket), the only place we establish a session
  is a plain controller (`OwnerSessionController`). LiveViews then read identity
  back through `on_mount(:ensure_owner, ...)`.
  """
  use MyoningApiWeb, :verified_routes
  use Gettext, backend: MyoningApiWeb.Gettext

  import Plug.Conn
  import Phoenix.Controller, only: [redirect: 2]

  alias MyoningApi.Auth
  alias MyoningApi.Auth.Owner

  @session_key "owner_id"
  @token_key "owner_token"

  # ---- dead-view (controller) -----------------------------------------

  @doc """
  Log an owner in: renew the session (fixation defense), stash their id plus
  the server-side session token, and redirect. The token is what makes
  revocation possible — rotating it in the DB (`Auth.rotate_session_token/1`)
  kills every issued cookie, which a purely signed session can't do.
  Pass `to:` to override the landing path (default `/admin`).
  """
  def log_in_owner(conn, %Owner{} = owner, opts \\ []) do
    owner = Auth.ensure_session_token(owner)

    conn
    |> renew_session()
    |> put_session(@session_key, owner.id)
    |> put_session(@token_key, owner.session_token)
    |> redirect(to: opts[:to] || ~p"/admin")
  end

  @doc "Clear the owner session and bounce to the login screen."
  def log_out_owner(conn) do
    conn
    |> renew_session()
    |> redirect(to: ~p"/admin/login")
  end

  # Renew + clear, but keep the buyer's cart token so logging in doesn't
  # silently empty a cart they were building.
  defp renew_session(conn) do
    cart = get_session(conn, "cart_token")
    conn = conn |> configure_session(renew: true) |> clear_session()
    if cart, do: put_session(conn, "cart_token", cart), else: conn
  end

  # ---- LiveView on_mount ----------------------------------------------

  @doc """
  `on_mount` hook for the `:admin` live_session. Loads the owner from the
  session on both the dead and connected mounts; halts to the login page when
  there's no valid session.
  """
  def on_mount(:ensure_owner, _params, session, socket) do
    with %Owner{} = owner <- load_owner(session[@session_key]),
         true <- session_token_valid?(owner, session[@token_key]) do
      {:cont, Phoenix.Component.assign(socket, :current_owner, owner)}
    else
      _ ->
        socket =
          socket
          |> Phoenix.LiveView.put_flash(:error, gettext("Inicia sesión para entrar a tu panel."))
          |> Phoenix.LiveView.redirect(to: ~p"/admin/login")

        {:halt, socket}
    end
  end

  # The cookie must carry the owner's CURRENT server-side token; a rotated
  # token (or a pre-rotation cookie) fails closed into the login screen.
  defp session_token_valid?(%Owner{session_token: current}, from_cookie),
    do: is_binary(current) and current != "" and from_cookie == current

  defp load_owner(nil), do: nil
  defp load_owner(id) when is_binary(id), do: Auth.get_owner(id)

  @doc """
  Fetch a store by slug **only if** it belongs to this owner. Returns
  `{:ok, store}` or `:error` — admin LiveViews use this to authorize the
  per-store routes (`/admin/:store_slug/...`).
  """
  def owned_store(%Owner{id: owner_id}, slug) when is_binary(slug) do
    case MyoningApi.Storefront.get_store_by_slug(slug) do
      %MyoningApi.Storefront.Store{owner_id: ^owner_id} = store -> {:ok, store}
      _ -> :error
    end
  end

  # ---- SOLO STG dev login ---------------------------------------------

  @doc """
  Whether the staging-only "enter as any demo store" shortcut is enabled.

  Driven by the `ALLOW_DEV_LOGIN` env var (read in `runtime.exs`). Production's
  `.env.prod` never sets it, so this is always `false` there — the dev-login
  controller action 404s and the login screen never renders the demo section.
  """
  def dev_login_enabled?, do: Application.get_env(:myoning_api, :allow_dev_login, false) == true
end
