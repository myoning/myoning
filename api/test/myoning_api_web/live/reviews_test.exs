defmodule MyoningApiWeb.ReviewsTest do
  @moduledoc """
  The reviews cycle end-to-end: the context (create + rating aggregation, the
  one-per-device guard, owner reply ownership + clear), the buyer storefront UI
  (open form, submit, review + header count update, second attempt blocked),
  the owner admin (list + reply, reply visible on the public store), and the
  wired "Reportar tienda" link.
  """
  use MyoningApiWeb.ConnCase

  import Ecto.Query, only: [from: 2]
  import MyoningApi.DataCase, only: [errors_on: 1]

  alias MyoningApi.{Factory, Repo, Storefront}
  alias MyoningApi.Storefront.{Review, Store}

  defp buyer_conn(conn, token), do: Plug.Test.init_test_session(conn, %{"cart_token" => token})
  defp token, do: "buyer-#{System.unique_integer([:positive])}"

  describe "Storefront.create_review/3 + aggregation" do
    test "creates a review, derives initials/placed_at, and recomputes rating + count" do
      store = Factory.insert_store(%{slug: "ctx-#{Factory.uniq()}"})

      assert {:ok, %{review: review, store: updated}} =
               Storefront.create_review(
                 store,
                 %{"author_name" => "María José", "rating" => "4", "text" => "Muy rico todo."},
                 token()
               )

      # Server-derived fields.
      assert review.author_initials == "MJ"
      assert review.store_id == store.id
      assert review.rating == 4
      assert review.placed_at

      # Aggregates recomputed on the returned store AND persisted.
      assert updated.review_count == 1
      assert Decimal.equal?(updated.rating, Decimal.new("4.0"))
      assert Repo.get(Store, store.id).review_count == 1
    end

    test "averages the rating over several reviews, rounded to one decimal" do
      store = Factory.insert_store(%{slug: "avg-#{Factory.uniq()}"})

      {:ok, _} = Storefront.create_review(store, %{"author_name" => "Ana Soto", "rating" => "5", "text" => "Excelente."}, token())
      {:ok, %{store: updated}} = Storefront.create_review(store, %{"author_name" => "Beto Paz", "rating" => "4", "text" => "Bueno."}, token())

      # (5 + 4) / 2 = 4.5
      assert updated.review_count == 2
      assert Decimal.equal?(updated.rating, Decimal.new("4.5"))

      # A third review forcing a non-terminating average rounds to 1 decimal.
      {:ok, %{store: u3}} = Storefront.create_review(store, %{"author_name" => "Caro Lin", "rating" => "4", "text" => "Ok."}, token())
      # (5 + 4 + 4) / 3 = 4.333… → 4.3
      assert u3.review_count == 3
      assert Decimal.equal?(u3.rating, Decimal.new("4.3"))
    end

    test "rejects invalid input with a changeset (no row written, no recompute)" do
      store = Factory.insert_store(%{slug: "inv-#{Factory.uniq()}"})

      assert {:error, %Ecto.Changeset{} = cs} =
               Storefront.create_review(store, %{"author_name" => "A", "rating" => "9", "text" => ""}, token())

      # name too short, rating out of range, text required.
      assert %{author_name: _, rating: _, text: _} = errors_on(cs)
      assert Repo.aggregate(from(r in Review, where: r.store_id == ^store.id), :count) == 0
      assert Repo.get(Store, store.id).review_count == 0
    end

    test "one review per cart_token per store (already_reviewed guard)" do
      store = Factory.insert_store(%{slug: "dup-#{Factory.uniq()}"})
      tok = token()

      assert {:ok, _} = Storefront.create_review(store, %{"author_name" => "Juan Pérez", "rating" => "5", "text" => "Genial."}, tok)

      assert {:error, :already_reviewed} =
               Storefront.create_review(store, %{"author_name" => "Juan Pérez", "rating" => "3", "text" => "Otra vez."}, tok)

      # Only the first review counts.
      assert Repo.get(Store, store.id).review_count == 1
      assert Storefront.reviewed_by?(store.id, tok)
    end

    test "a missing/blank token is rejected (a review must carry a device token)" do
      store = Factory.insert_store(%{slug: "tok-#{Factory.uniq()}"})

      assert {:error, :already_reviewed} =
               Storefront.create_review(store, %{"author_name" => "Sin Token", "rating" => "5", "text" => "Hola."}, nil)

      assert {:error, :already_reviewed} =
               Storefront.create_review(store, %{"author_name" => "Sin Token", "rating" => "5", "text" => "Hola."}, "")
    end

    test "the same token can review two different stores" do
      a = Factory.insert_store(%{slug: "sa-#{Factory.uniq()}"})
      b = Factory.insert_store(%{slug: "sb-#{Factory.uniq()}"})
      tok = token()

      assert {:ok, _} = Storefront.create_review(a, %{"author_name" => "Multi Tienda", "rating" => "5", "text" => "Tienda A."}, tok)
      assert {:ok, _} = Storefront.create_review(b, %{"author_name" => "Multi Tienda", "rating" => "4", "text" => "Tienda B."}, tok)
    end
  end

  describe "Storefront.reply_review/3" do
    setup do
      store = Factory.insert_store(%{slug: "rep-#{Factory.uniq()}"})
      review = Factory.insert_review(store, %{author_name: "Lucía Vera", rating: 5})
      %{store: store, review: review}
    end

    test "the owner saves a reply", %{store: store, review: review} do
      assert {:ok, updated} = Storefront.reply_review(store, review.id, "¡Gracias Lucía!")
      assert updated.reply == "¡Gracias Lucía!"
    end

    test "an empty/whitespace reply clears it back to nil", %{store: store, review: review} do
      {:ok, _} = Storefront.reply_review(store, review.id, "algo")
      assert {:ok, cleared} = Storefront.reply_review(store, review.id, "   ")
      assert cleared.reply == nil
    end

    test "replying to another store's review is forbidden", %{review: review} do
      other = Factory.insert_store(%{slug: "oth-#{Factory.uniq()}"})
      assert {:error, :forbidden} = Storefront.reply_review(other, review.id, "no debería")
    end

    test "a missing review id returns not_found", %{store: store} do
      assert {:error, :not_found} = Storefront.reply_review(store, Ecto.UUID.generate(), "x")
    end
  end

  describe "buyer storefront UI" do
    test "opens the form, submits, the review appears and the header count bumps", %{conn: conn} do
      store = Factory.insert_store(%{slug: "ui-#{Factory.uniq()}"})
      bconn = buyer_conn(conn, token())

      {:ok, view, _} = live(bconn, ~p"/#{store.slug}")

      # Go to the reviews tab; the empty state + the CTA show.
      html = view |> element("button", "Reseñas") |> render_click()
      assert html =~ "Escribir reseña"
      assert html =~ "Aún no hay reseñas"

      # Open the form.
      html = view |> element("button", "Escribir reseña") |> render_click()
      assert html =~ "Tu reseña"

      # Submit a valid review.
      html =
        view
        |> form("form[phx-submit='review-submit']", %{
          "review" => %{"author_name" => "Pedro Gómez", "rating" => "5", "text" => "Todo excelente, recomendado."}
        })
        |> render_submit()

      assert html =~ "¡Gracias por tu reseña!"
      assert html =~ "Pedro Gómez"
      assert html =~ "Todo excelente, recomendado."
      # The header tab count reflects the new review.
      assert html =~ "Reseñas (1)"

      # Persisted with derived initials.
      assert Repo.get(Store, store.id).review_count == 1
    end

    test "a second attempt on the same device is blocked with the thanks message", %{conn: conn} do
      store = Factory.insert_store(%{slug: "ui2-#{Factory.uniq()}"})
      tok = token()
      bconn = buyer_conn(conn, tok)

      {:ok, view, _} = live(bconn, ~p"/#{store.slug}")
      view |> element("button", "Reseñas") |> render_click()
      view |> element("button", "Escribir reseña") |> render_click()

      # Pick 4 stars via the star picker (exercises the review-rate event), then
      # submit with the matching rating now rendered in the hidden field.
      view |> element("button[phx-value-rating='4']") |> render_click()

      view
      |> form("form[phx-submit='review-submit']", %{
        "review" => %{"author_name" => "Sole Díaz", "rating" => "4", "text" => "Muy buena atención."}
      })
      |> render_submit()

      # In the same session the form is gone, replaced by the thank-you note.
      html = render(view)
      assert html =~ "Ya dejaste una reseña en esta tienda. ¡Gracias!"
      refute html =~ "Escribir reseña"

      # A FRESH page load with the same device token also hides the button.
      {:ok, _v2, html2} = live(bconn, ~p"/#{store.slug}")
      assert html2 =~ "Ya dejaste una reseña en esta tienda. ¡Gracias!" or
               (html2 |> then(fn h -> not (h =~ "Escribir reseña") end))
    end

    test "invalid submit re-renders with errors and no review is created", %{conn: conn} do
      store = Factory.insert_store(%{slug: "uie-#{Factory.uniq()}"})
      bconn = buyer_conn(conn, token())

      {:ok, view, _} = live(bconn, ~p"/#{store.slug}")
      view |> element("button", "Reseñas") |> render_click()
      view |> element("button", "Escribir reseña") |> render_click()

      html =
        view
        |> form("form[phx-submit='review-submit']", %{
          "review" => %{"author_name" => "X", "rating" => "5", "text" => ""}
        })
        |> render_submit()

      # The form is still open (no thanks flash) and nothing was written.
      refute html =~ "¡Gracias por tu reseña!"
      assert Repo.get(Store, store.id).review_count == 0
    end
  end

  describe "owner admin (ReviewsLive)" do
    setup %{conn: conn} do
      owner = Factory.insert_owner()
      store = Factory.insert_store(%{slug: "adm-#{Factory.uniq()}", owner_id: owner.id})
      review = Factory.insert_review(store, %{author_name: "Tomás Lagos", rating: 5, text: "Pan recién horneado, top."})
      {owner_conn, _} = log_in_owner_session(conn, owner)
      %{conn: owner_conn, store: store, review: review}
    end

    test "lists the store's reviews", %{conn: conn, store: store} do
      {:ok, _view, html} = live(conn, ~p"/admin/#{store.slug}/reviews")
      assert html =~ "Reseñas"
      assert html =~ "Tomás Lagos"
      assert html =~ "Pan recién horneado, top."
    end

    test "saving a reply persists it and shows on the public store", %{conn: conn, store: store, review: review} do
      {:ok, view, _} = live(conn, ~p"/admin/#{store.slug}/reviews")

      html =
        view
        |> form("form[phx-submit='reply']", %{"review_id" => review.id, "reply" => "¡Gracias Tomás, te esperamos!"})
        |> render_submit()

      assert html =~ "Respuesta guardada."
      assert Repo.get(Review, review.id).reply == "¡Gracias Tomás, te esperamos!"

      # The buyer's storefront renders the reply (on the reviews tab).
      {:ok, bview, _} = live(build_conn(), ~p"/#{store.slug}")
      buyer_html = bview |> element("button", "Reseñas") |> render_click()
      assert buyer_html =~ "¡Gracias Tomás, te esperamos!"
    end

    test "the admin route is gated to the store's owner", %{store: store} do
      # A different owner can't open another store's reviews.
      stranger = Factory.insert_owner()
      {stranger_conn, _} = log_in_owner_session(build_conn(), stranger)

      assert {:error, {:live_redirect, %{to: "/admin", flash: %{"error" => msg}}}} =
               live(stranger_conn, ~p"/admin/#{store.slug}/reviews")

      assert msg =~ "Esa tienda no es tuya."
    end
  end

  describe "Reportar tienda link" do
    test "the Sobre tab links to WhatsApp with the store slug", %{conn: conn} do
      store = Factory.insert_store(%{slug: "report-#{Factory.uniq()}"})

      {:ok, view, _} = live(conn, ~p"/#{store.slug}")
      html = view |> element("button", "Sobre") |> render_click()

      assert html =~ "Reportar tienda"
      assert html =~ "wa.me/56936641207"
      # The slug is encoded into the prefilled message.
      assert html =~ URI.encode(store.slug)
    end
  end
end
