defmodule MyoningApi.Repo.Migrations.AddLeadsPeriodToStores do
  use Ecto.Migration

  # Monthly window ("YYYY-MM") the leads_used counter belongs to. The counter
  # resets lazily: a row stamped with an older period reads as 0 and the next
  # order write re-stamps it — no scheduled job needed.
  def change do
    alter table(:stores) do
      add :leads_period, :string
    end
  end
end
