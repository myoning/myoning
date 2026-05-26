defmodule MyoningApiWeb.Uploads do
  @moduledoc """
  Persist LiveView-uploaded images to the configured uploads dir and return
  their public `/uploads/...` URLs. Shared by the product and store editors.

  In dev/test the dir defaults to `priv/static/uploads` (served by Plug.Static);
  on staging/prod `UPLOADS_DIR` points at a persistent dir nginx serves at
  `/uploads` (survives release redeploys).
  """

  @doc "Consume the named upload(s), writing each to disk; returns the URL list."
  def consume(socket, name) do
    Phoenix.LiveView.consume_uploaded_entries(socket, name, fn %{path: path}, entry ->
      File.mkdir_p!(dir())
      filename = Ecto.UUID.generate() <> ext(entry)
      File.cp!(path, Path.join(dir(), filename))
      {:ok, "/uploads/" <> filename}
    end)
  end

  def dir do
    Application.get_env(:myoning_api, :uploads_dir) ||
      Application.app_dir(:myoning_api, "priv/static/uploads")
  end

  def ext(%{client_type: "image/png"}), do: ".png"
  def ext(%{client_type: "image/webp"}), do: ".webp"
  def ext(_), do: ".jpg"
end
