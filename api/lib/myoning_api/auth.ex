defmodule MyoningApi.Auth do
  @moduledoc """
  Phone-based OTP login for store owners. WhatsApp delivers the code.

  Flow:
    1. Client posts {phone} → request_otp/1 generates 6-digit code,
       hashes it, stores it with a 5-minute expiry, and sends the
       plain code via WhatsApp Cloud API.
    2. Client posts {phone, code} → verify_otp/2 looks up the latest
       unconsumed OTP for that phone, verifies the hash, marks it
       consumed, finds-or-creates the owner, returns a signed JWT.
    3. Authenticated requests carry the JWT in the Authorization
       header; `MyoningApiWeb.Plugs.Authenticate` validates and loads
       `conn.assigns[:current_owner]`.
  """

  import Ecto.Query, warn: false
  alias MyoningApi.Repo
  alias MyoningApi.Auth.{Otp, Owner, Token}

  defp whatsapp_impl,
    do: Application.get_env(:myoning_api, :whatsapp_impl, MyoningApi.Whatsapp)

  @code_lifetime_minutes 5
  @max_attempts 5
  @rate_limit_seconds 30

  @doc """
  Generate, store, and send a one-time code.

  Returns `{:ok, :sent}` if the code was dispatched (or would have been
  dispatched in test). Returns `{:error, reason}` on rate-limit or
  WhatsApp failure.
  """
  def request_otp(phone) when is_binary(phone) do
    phone = do_normalize_phone(phone)

    cond do
      not valid_e164?(phone) ->
        {:error, :invalid_phone}

      rate_limited?(phone) ->
        {:error, :rate_limited}

      true ->
        code = generate_code()
        hash = Bcrypt.hash_pwd_salt(code)
        expires_at = DateTime.utc_now() |> DateTime.add(@code_lifetime_minutes * 60, :second) |> DateTime.truncate(:second)

        {:ok, _otp} =
          %Otp{}
          |> Otp.changeset(%{
            phone_e164: phone,
            code_hash: hash,
            expires_at: expires_at,
            attempts: 0
          })
          |> Repo.insert()

        case whatsapp_impl().send_otp(phone, code) do
          :ok -> {:ok, :sent}
          {:error, reason} -> {:error, {:whatsapp, reason}}
        end
    end
  end

  @doc """
  Verify a code. On success, returns `{:ok, owner, jwt}`.
  """
  def verify_otp(phone, code) when is_binary(phone) and is_binary(code) do
    phone = do_normalize_phone(phone)
    now = DateTime.utc_now() |> DateTime.truncate(:second)

    otp =
      Otp
      |> where([o], o.phone_e164 == ^phone and is_nil(o.consumed_at) and o.expires_at > ^now)
      |> order_by(desc: :inserted_at)
      |> limit(1)
      |> Repo.one()

    cond do
      is_nil(otp) ->
        {:error, :no_active_code}

      otp.attempts >= @max_attempts ->
        {:error, :too_many_attempts}

      not Bcrypt.verify_pass(code, otp.code_hash) ->
        otp |> Ecto.Changeset.change(attempts: otp.attempts + 1) |> Repo.update!()
        {:error, :invalid_code}

      true ->
        otp
        |> Ecto.Changeset.change(consumed_at: now, attempts: otp.attempts + 1)
        |> Repo.update!()

        owner = upsert_owner(phone, now)
        jwt = Token.sign(owner.id)
        {:ok, owner, jwt}
    end
  end

  @doc "Look up an owner by id (for plug)."
  def get_owner(id), do: Repo.get(Owner, id)

  @doc "Update the owner's display name (shown in the admin header)."
  def update_display_name(%Owner{} = owner, name) do
    name = name |> to_string() |> String.trim()
    name = if name == "", do: nil, else: name

    owner
    |> Ecto.Changeset.change(display_name: name)
    |> Ecto.Changeset.validate_length(:display_name, max: 60)
    |> Repo.update()
  end

  @doc """
  Make sure the owner has a server-side session token, generating one on
  first login. The signed admin cookie must carry the current value (see
  `MyoningApiWeb.OwnerAuth`), which is what makes revocation possible at all.
  """
  def ensure_session_token(%Owner{session_token: t} = owner) when is_binary(t) and t != "",
    do: owner

  def ensure_session_token(%Owner{} = owner) do
    owner
    |> Ecto.Changeset.change(session_token: random_session_token())
    |> Repo.update!()
  end

  @doc """
  Rotate the owner's session token — instantly invalidates EVERY issued admin
  cookie for this owner ("sign out everywhere"). Ops/recovery tool for now;
  a UI can call it later.
  """
  def rotate_session_token(%Owner{} = owner) do
    owner
    |> Ecto.Changeset.change(session_token: random_session_token())
    |> Repo.update!()
  end

  defp random_session_token,
    do: Base.url_encode64(:crypto.strong_rand_bytes(16), padding: false)

  @doc """
  Normalize a phone string (trim + strip whitespace) so the same number keys
  consistently across storage and rate-limit buckets. Exposed for the OTP
  controller's per-phone cap; the OTP flow normalizes internally too.
  """
  def normalize_phone(phone) when is_binary(phone), do: do_normalize_phone(phone)

  # ---- helpers ---------------------------------------------------------

  defp generate_code do
    :crypto.strong_rand_bytes(4)
    |> :binary.bin_to_list()
    |> Enum.reduce(0, fn b, acc -> acc * 256 + b end)
    |> rem(1_000_000)
    |> Integer.to_string()
    |> String.pad_leading(6, "0")
  end

  defp upsert_owner(phone, now) do
    case Repo.get_by(Owner, phone_e164: phone) do
      nil ->
        {:ok, owner} =
          %Owner{}
          |> Owner.changeset(%{phone_e164: phone, last_login_at: now})
          |> Repo.insert()

        owner

      owner ->
        owner
        |> Ecto.Changeset.change(last_login_at: now)
        |> Repo.update!()
    end
  end

  defp rate_limited?(phone) do
    cutoff = DateTime.utc_now() |> DateTime.add(-@rate_limit_seconds, :second)

    Otp
    |> where([o], o.phone_e164 == ^phone and o.inserted_at > ^cutoff)
    |> Repo.exists?()
  end

  defp do_normalize_phone(phone) do
    phone
    |> String.trim()
    |> String.replace(~r/\s+/, "")
  end

  defp valid_e164?(phone) do
    Regex.match?(~r/^\+\d{8,15}$/, phone)
  end
end
