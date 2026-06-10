defmodule MyoningApi.Repo.Migrations.AddSessionTokenToOwners do
  use Ecto.Migration

  # Server-side session version for the owner admin: the signed cookie must
  # match this token, so rotating it instantly invalidates every issued
  # cookie (the revocation a pure signed-cookie session can't do).
  def change do
    alter table(:owners) do
      add :session_token, :string
    end
  end
end
