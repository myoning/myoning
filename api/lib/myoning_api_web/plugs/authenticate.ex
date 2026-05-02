defmodule MyoningApiWeb.Plugs.Authenticate do
  @moduledoc """
  Reads `Authorization: Bearer <jwt>` from the request, verifies it,
  and assigns the matching `MyoningApi.Auth.Owner` to
  `conn.assigns[:current_owner]`. On failure, halts with 401.
  """

  import Plug.Conn

  alias MyoningApi.Auth
  alias MyoningApi.Auth.Token

  def init(opts), do: opts

  def call(conn, _opts) do
    with [bearer] <- get_req_header(conn, "authorization"),
         "Bearer " <> jwt <- bearer,
         {:ok, owner_id} <- Token.verify_jwt(jwt),
         %Auth.Owner{} = owner <- Auth.get_owner(owner_id) do
      assign(conn, :current_owner, owner)
    else
      _ ->
        conn
        |> put_resp_content_type("application/json")
        |> send_resp(401, ~s({"error":"unauthorized"}))
        |> halt()
    end
  end
end
