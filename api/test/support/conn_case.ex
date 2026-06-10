defmodule MyoningApiWeb.ConnCase do
  @moduledoc """
  This module defines the test case to be used by
  tests that require setting up a connection.

  Such tests rely on `Phoenix.ConnTest` and also
  import other functionality to make it easier
  to build common data structures and query the data layer.

  Finally, if the test case interacts with the database,
  we enable the SQL sandbox, so changes done to the database
  are reverted at the end of every test. If you are using
  PostgreSQL, you can even run database tests asynchronously
  by setting `use MyoningApiWeb.ConnCase, async: true`, although
  this option is not recommended for other databases.
  """

  use ExUnit.CaseTemplate

  using do
    quote do
      # The default endpoint for testing
      @endpoint MyoningApiWeb.Endpoint

      use MyoningApiWeb, :verified_routes

      # Import conveniences for testing with connections
      import Plug.Conn
      import Phoenix.ConnTest
      import Phoenix.LiveViewTest
      import MyoningApiWeb.ConnCase
    end
  end

  setup tags do
    MyoningApi.DataCase.setup_sandbox(tags)
    {:ok, conn: Phoenix.ConnTest.build_conn()}
  end

  @doc "Insert an owner and return a {conn, owner} authenticated with a JWT."
  def login_owner(conn, attrs \\ %{}) do
    phone = Map.get(attrs, :phone_e164, "+56999990000")

    {:ok, owner} =
      %MyoningApi.Auth.Owner{}
      |> MyoningApi.Auth.Owner.changeset(Map.merge(%{phone_e164: phone}, attrs))
      |> MyoningApi.Repo.insert()

    jwt = MyoningApi.Auth.Token.sign(owner.id)
    conn = Plug.Conn.put_req_header(conn, "authorization", "Bearer #{jwt}")
    {conn, owner}
  end

  @doc """
  Put an owner into the session cookie (LiveView admin auth) and return
  `{conn, owner}`. Creates an owner when one isn't passed.
  """
  def log_in_owner_session(conn, owner \\ nil) do
    owner = owner || MyoningApi.Factory.insert_owner()
    # Same shape OwnerAuth.log_in_owner writes: id + current session token.
    owner = MyoningApi.Auth.ensure_session_token(owner)

    conn =
      Plug.Test.init_test_session(conn, %{
        "owner_id" => owner.id,
        "owner_token" => owner.session_token
      })

    {conn, owner}
  end
end
