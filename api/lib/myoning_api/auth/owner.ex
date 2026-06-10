defmodule MyoningApi.Auth.Owner do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  schema "owners" do
    field :phone_e164, :string
    field :display_name, :string
    field :last_login_at, :utc_datetime
    # Server-side session version: signed cookies must carry the current value
    # (see MyoningApiWeb.OwnerAuth). Never cast from input; set by Auth.
    field :session_token, :string

    has_many :stores, MyoningApi.Storefront.Store, foreign_key: :owner_id

    timestamps(type: :utc_datetime)
  end

  @required ~w(phone_e164)a
  @optional ~w(display_name last_login_at)a

  def changeset(owner, attrs) do
    owner
    |> cast(attrs, @required ++ @optional)
    |> validate_required(@required)
    |> validate_format(:phone_e164, ~r/^\+\d{8,15}$/)
    |> unique_constraint(:phone_e164)
  end
end
