defmodule MyoningApiWeb.OwnerSessionResendTest do
  @moduledoc """
  Regression test for the "stranded on the phone screen" bug: a user who taps
  "Enviar código" twice quickly hits the per-phone resend guard on the second
  POST, but a valid code from the FIRST send is already in their WhatsApp. The
  second response must still land on the verify screen (not bounce back to
  the phone form) so they have somewhere to type the code they already got.
  """
  use MyoningApiWeb.ConnCase

  alias MyoningApi.RateLimiter

  setup do
    RateLimiter.reset_all()
    :ok
  end

  defp post_login(conn, phone) do
    conn
    |> Plug.Conn.put_private(:plug_skip_csrf_protection, true)
    |> post(~p"/admin/login", %{"phone" => phone})
  end

  test "resending too soon still lands on the verify screen", %{conn: conn} do
    phone = "+56990000099"

    assert html_response(post_login(conn, phone), 200) =~ "Código de 6 dígitos"

    response = html_response(post_login(conn, phone), 200)
    assert response =~ "Código de 6 dígitos"
    assert response =~ "escríbelo aquí"
  end
end
