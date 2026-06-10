defmodule MyoningApiWeb.ErrorHTML do
  @moduledoc """
  HTML error pages for browser requests (the JSON API keeps ErrorJSON; the
  format is negotiated per request via `render_errors` in config.exs).

  404/500 have branded standalone templates (no root layout — the error path
  must not depend on assets or layout assigns). Anything else falls back to
  the bare status message.
  """
  use MyoningApiWeb, :html

  embed_templates "error_html/*"

  def render(template, _assigns) do
    Phoenix.Controller.status_message_from_template(template)
  end
end
