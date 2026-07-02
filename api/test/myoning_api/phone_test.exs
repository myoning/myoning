defmodule MyoningApi.PhoneTest do
  @moduledoc """
  Chile-first phone normalization matrix. Real-user bug: an owner typed
  "912345678" (bare Chilean mobile, no +56) and login rejected it.
  """
  use MyoningApiWeb.ConnCase

  alias MyoningApi.Phone
  alias MyoningApi.RateLimiter
  alias MyoningApi.Storefront.Store

  setup do
    RateLimiter.reset_all()
    :ok
  end

  describe "normalize/1" do
    test "bare Chilean mobile (9 + 8 digits) gets +56 prefixed" do
      assert Phone.normalize("912345678") == "+56912345678"
    end

    test "spaced/dashed Chilean mobile is stripped then prefixed" do
      assert Phone.normalize("9 1234 5678") == "+56912345678"
    end

    test "56 + mobile with no plus gets + prefixed" do
      assert Phone.normalize("56912345678") == "+56912345678"
    end

    test "old trunk-zero habit (0 + 9 + 8 digits) drops the 0 and prefixes +56" do
      assert Phone.normalize("0912345678") == "+56912345678"
    end

    test "already-international numbers are left unchanged" do
      assert Phone.normalize("+56912345678") == "+56912345678"
      assert Phone.normalize("+14155550100") == "+14155550100"
    end

    test "garbage input is left unchanged for downstream validation to reject" do
      assert Phone.normalize("hola") == "hola"
    end
  end

  describe "POST /admin/login with a bare Chilean mobile" do
    defp post_login(conn, phone) do
      conn
      |> Plug.Conn.put_private(:plug_skip_csrf_protection, true)
      |> post(~p"/admin/login", %{"phone" => phone})
    end

    test "912345678 reaches the verify screen", %{conn: conn} do
      assert html_response(post_login(conn, "912345678"), 200) =~ "Revisa tu WhatsApp"
    end
  end

  describe "Store.owner_changeset/2 whatsapp_phone normalization" do
    test "912345678 persists as +56912345678" do
      changeset =
        Store.owner_changeset(%Store{}, %{
          slug: "panaderia-vero",
          name: "Panadería Vero",
          whatsapp_phone: "912345678"
        })

      assert changeset.valid?
      assert Ecto.Changeset.get_change(changeset, :whatsapp_phone) == "+56912345678"
    end
  end
end
