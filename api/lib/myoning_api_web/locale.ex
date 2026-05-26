defmodule MyoningApiWeb.Locale do
  @moduledoc """
  Locale negotiation. myoning launches in Chile (default `es`) but is built to
  go global: every user-facing string flows through Gettext, and this module
  decides which language to serve a given visitor.

  Two entry points share one decision (`pick/3`):

    * `call/2` — a plug in the `:browser` pipeline. Runs on the initial HTTP
      request (the dead render and the page that boots LiveView). It picks the
      locale from, in order: an explicit `?lang=` switch, the session, then the
      browser's `Accept-Language`. The choice is written back to the session so
      it survives navigation.
    * `on_mount/4` — a LiveView hook. The live socket is a fresh process with no
      `Accept-Language` and no access to the plug's `Gettext.put_locale`, so it
      simply replays the locale the plug already stored in the session.

  Code/identifiers stay English (see CLAUDE.md "English first"); only the
  rendered copy is translated. Source msgids are Spanish, so `es` needs no
  catalog — `en` and future locales live in `priv/gettext/<locale>`.
  """
  import Plug.Conn

  @backend MyoningApiWeb.Gettext
  @supported ~w(es en)
  @default "es"

  @doc "Locales the app can serve."
  def supported, do: @supported

  @doc "Fallback locale (the launch language)."
  def default, do: @default

  # --- Plug: initial HTTP request / dead render --------------------------

  def init(opts), do: opts

  def call(conn, _opts) do
    conn = fetch_query_params(conn)
    locale = pick(conn.query_params["lang"], get_session(conn, "locale"), conn)
    Gettext.put_locale(@backend, locale)
    put_session(conn, "locale", locale)
  end

  # --- LiveView on_mount: replays the session's choice -------------------

  def on_mount(:set_locale, _params, session, socket) do
    Gettext.put_locale(@backend, valid(session["locale"]) || @default)
    {:cont, socket}
  end

  # --- negotiation -------------------------------------------------------

  # Explicit ?lang= wins (a deliberate switch), then a remembered session
  # choice, then the browser's Accept-Language, then the launch default.
  defp pick(param, session, conn) do
    valid(param) || valid(session) || from_accept_language(conn) || @default
  end

  defp from_accept_language(conn) do
    conn
    |> get_req_header("accept-language")
    |> List.first()
    |> parse_accept_language()
  end

  defp parse_accept_language(nil), do: nil

  defp parse_accept_language(header) do
    header
    |> String.split(",")
    |> Enum.map(fn part ->
      part
      |> String.split(";")
      |> List.first()
      |> String.trim()
      |> String.slice(0, 2)
      |> String.downcase()
    end)
    |> Enum.find(&(&1 in @supported))
  end

  defp valid(locale) when locale in @supported, do: locale
  defp valid(_), do: nil
end
