defmodule MyoningApi.Auth.Otp do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  schema "auth_otps" do
    field :phone_e164, :string
    field :code_hash, :string
    field :expires_at, :utc_datetime
    field :consumed_at, :utc_datetime
    field :attempts, :integer, default: 0

    timestamps(type: :utc_datetime, updated_at: false)
  end

  @required ~w(phone_e164 code_hash expires_at)a
  @optional ~w(consumed_at attempts)a

  def changeset(otp, attrs) do
    otp
    |> cast(attrs, @required ++ @optional)
    |> validate_required(@required)
  end
end
