defmodule MyoningApiWeb.NotFoundError do
  @moduledoc """
  Raised when a public URL doesn't resolve to anything (dead store slug,
  missing resource). Carries `plug_status: 404`, so Phoenix renders the real
  HTML 404 page instead of a soft-404 redirect — crawlers must see the status,
  not a 302 to the directory.
  """
  defexception message: "not found", plug_status: 404
end
