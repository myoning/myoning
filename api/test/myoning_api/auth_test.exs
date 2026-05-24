defmodule MyoningApi.AuthTest do
  use MyoningApi.DataCase, async: true

  alias MyoningApi.{Auth, Repo}
  alias MyoningApi.Auth.{Otp, Owner, Token}

  # WhatsApp delivery is stubbed via Application config; per-test
  # callbacks live in the process dictionary (see WhatsappStub).
  setup do
    Process.put(:whatsapp_stub, fn _phone, _code -> :ok end)
    :ok
  end

  describe "request_otp/1" do
    test "rejects malformed phones" do
      assert {:error, :invalid_phone} = Auth.request_otp("123")
      assert {:error, :invalid_phone} = Auth.request_otp("+123")
      assert {:error, :invalid_phone} = Auth.request_otp("notaphone")
    end

    test "stores a hashed code (never plaintext) and dispatches via WhatsApp" do
      ref = self()
      Process.put(:whatsapp_stub, fn phone, code ->
        send(ref, {:sent, phone, code})
        :ok
      end)

      assert {:ok, :sent} = Auth.request_otp("+56999990001")
      assert_received {:sent, "+56999990001", code}
      assert byte_size(code) == 6

      otp = Repo.one(Otp)
      assert otp.phone_e164 == "+56999990001"
      refute otp.code_hash == code
      assert Bcrypt.verify_pass(code, otp.code_hash)
    end

    test "rate-limits a second request within 30 seconds" do
      assert {:ok, :sent} = Auth.request_otp("+56999990002")
      assert {:error, :rate_limited} = Auth.request_otp("+56999990002")
    end

    test "surfaces WhatsApp delivery failures" do
      Process.put(:whatsapp_stub, fn _, _ -> {:error, :boom} end)

      assert {:error, {:whatsapp, :boom}} = Auth.request_otp("+56999990003")
    end
  end

  describe "verify_otp/2" do
    test "exchanges a fresh code for a JWT and creates the owner" do
      ref = self()
      Process.put(:whatsapp_stub, fn _phone, code ->
        send(ref, {:code, code})
        :ok
      end)

      assert {:ok, :sent} = Auth.request_otp("+56999990010")
      assert_received {:code, code}

      assert {:ok, owner, jwt} = Auth.verify_otp("+56999990010", code)
      assert owner.phone_e164 == "+56999990010"
      assert {:ok, sub} = Token.verify_jwt(jwt)
      assert sub == owner.id
    end

    test "marks the OTP as consumed; second use fails" do
      ref = self()
      Process.put(:whatsapp_stub, fn _phone, code ->
        send(ref, {:code, code})
        :ok
      end)

      assert {:ok, :sent} = Auth.request_otp("+56999990011")
      assert_received {:code, code}

      assert {:ok, _owner, _jwt} = Auth.verify_otp("+56999990011", code)
      assert {:error, :no_active_code} = Auth.verify_otp("+56999990011", code)
    end

    test "wrong codes increment attempts and lock at 5" do
      ref = self()
      Process.put(:whatsapp_stub, fn _phone, code ->
        send(ref, {:code, code})
        :ok
      end)

      assert {:ok, :sent} = Auth.request_otp("+56999990012")
      assert_received {:code, _real}

      for _ <- 1..5 do
        assert {:error, :invalid_code} = Auth.verify_otp("+56999990012", "000000")
      end

      assert {:error, :too_many_attempts} = Auth.verify_otp("+56999990012", "000000")
    end

    test "expired codes are rejected" do
      {:ok, otp} =
        %Otp{}
        |> Otp.changeset(%{
          phone_e164: "+56999990013",
          code_hash: Bcrypt.hash_pwd_salt("123456"),
          expires_at: DateTime.utc_now() |> DateTime.add(-60, :second) |> DateTime.truncate(:second)
        })
        |> Repo.insert()

      assert otp.id
      assert {:error, :no_active_code} = Auth.verify_otp("+56999990013", "123456")
    end

    test "subsequent logins find-or-create idempotently" do
      ref = self()
      Process.put(:whatsapp_stub, fn _phone, code ->
        send(ref, {:code, code})
        :ok
      end)

      Process.sleep(0)
      assert {:ok, :sent} = Auth.request_otp("+56999990014")
      assert_received {:code, c1}
      assert {:ok, owner1, _} = Auth.verify_otp("+56999990014", c1)

      # Bypass rate limit by inserting a fresh OTP directly
      now = DateTime.utc_now() |> DateTime.truncate(:second)
      {:ok, _} =
        %Otp{}
        |> Otp.changeset(%{
          phone_e164: "+56999990014",
          code_hash: Bcrypt.hash_pwd_salt("424242"),
          expires_at: DateTime.add(now, 300, :second)
        })
        |> Repo.insert()

      assert {:ok, owner2, _} = Auth.verify_otp("+56999990014", "424242")
      assert owner2.id == owner1.id
      assert Repo.aggregate(Owner, :count) == 1
    end
  end

  describe "Token.verify_jwt/1" do
    test "accepts a freshly signed token" do
      jwt = Token.sign("11111111-1111-1111-1111-111111111111")
      assert {:ok, "11111111-1111-1111-1111-111111111111"} = Token.verify_jwt(jwt)
    end

    test "rejects a token with a tampered signature (constant-time compare)" do
      jwt = Token.sign("22222222-2222-2222-2222-222222222222")
      [h, p, _sig] = String.split(jwt, ".", parts: 3)
      forged = Enum.join([h, p, "deadbeefdeadbeefdeadbeef"], ".")

      assert {:error, :invalid_token} = Token.verify_jwt(forged)
    end

    test "rejects a token whose payload was swapped under a stale signature" do
      good = Token.sign("33333333-3333-3333-3333-333333333333")
      [_h, _p, sig] = String.split(good, ".", parts: 3)

      other = Token.sign("44444444-4444-4444-4444-444444444444")
      [h2, p2, _sig2] = String.split(other, ".", parts: 3)

      # Right structure, but the signature doesn't match this header/payload.
      forged = Enum.join([h2, p2, sig], ".")
      assert {:error, :invalid_token} = Token.verify_jwt(forged)
    end

    test "rejects malformed and non-binary tokens" do
      assert {:error, :invalid_token} = Token.verify_jwt("not-a-jwt")
      assert {:error, :invalid_token} = Token.verify_jwt("only.two")
      assert {:error, :invalid_token} = Token.verify_jwt(12_345)
      assert {:error, :invalid_token} = Token.verify_jwt(nil)
    end
  end
end
