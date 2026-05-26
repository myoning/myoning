defmodule MyoningApiWeb.Layouts do
  @moduledoc """
  Holds the document layouts. `root.html.heex` is the HTML skeleton applied to
  every page (set via the `:browser` pipeline's `put_root_layout`).
  """
  use MyoningApiWeb, :html

  embed_templates "layouts/*"
end
