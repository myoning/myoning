import Ecto.Query
alias MyoningApi.Repo
alias MyoningApi.Storefront.{Store, Product, ProductVariant, ProductPickupSlot, Review}

# Idempotent: if Vero already exists, leave her alone.
vero =
  case Repo.get_by(Store, slug: "vero") do
    nil ->
      {:ok, store} =
        %Store{}
        |> Store.changeset(%{
          slug: "vero",
          name: "Las tortas de Vero",
          emoji: "🍰",
          description:
            "Tortas, lemon pies y galletas horneadas en casa. Encargos con un día de aviso.",
          city: "Providencia",
          building: "Edificio Los Cuentos",
          whatsapp_phone: "+56912345678",
          rating: Decimal.new("4.9"),
          review_count: 148,
          sales_count: 412,
          years_active: 2,
          bg_color: "#F5E1C8",
          is_paused: false,
          leads_used: 248,
          leads_cap: 1000,
          opening_days: ~w(mar mie jue vie sab),
          pickup_hours: "17:00 a 20:00",
          policy:
            "Cambios y cancelaciones hasta 24 horas antes del retiro. Después de eso, el pedido se cobra completo.",
          bio:
            "Soy Vero, vivo en el piso 8 desde el 2020. Empecé a hornear en pandemia y ahora vendo tortas y lemon pie a vecinos y vecinas del edificio. Todo se hornea en mi cocina, sin conservantes, con ingredientes que compro en la feria de Pío Nono."
        })
        |> Repo.insert()

      store

    existing ->
      existing
  end

products_payload = [
  %{
    name: "Tres leches de chocolate",
    description:
      "Bizcocho de cacao bañado en mezcla de tres leches y manjar. Para 8 porciones.",
    price: 18000,
    stock: 5,
    status: "available",
    gradient: ["#6B4226", "#3E2615"],
    position: 1,
    variants: [
      %{name: "Pequeña", price_delta: -3000, position: 1},
      %{name: "Mediana", is_default: true, position: 2},
      %{name: "Grande", price_delta: 6000, position: 3}
    ],
    pickup_slots: [
      %{day_label: "Vie 30 may", hours: "17:00–19:00", position: 1},
      %{day_label: "Sáb 31 may", hours: "11:00–13:00", position: 2},
      %{day_label: "Sáb 31 may", hours: "17:00–19:00", position: 3}
    ]
  },
  %{
    name: "Lemon pie clásico",
    description:
      "Masa quebrada con crema de limón y merengue italiano. Para 6 porciones.",
    price: 15000,
    stock: 3,
    status: "available",
    gradient: ["#E8C547", "#B89425"],
    position: 2
  },
  %{
    name: "Pack 12 galletas chip",
    description:
      "Galletas de mantequilla con chips de chocolate. Pack de 12 unidades.",
    price: 8500,
    stock: 12,
    status: "available",
    gradient: ["#C2956A", "#7E5B36"],
    position: 3
  },
  %{
    name: "Brownie con nuez",
    description: "Bandeja de 9 brownies con nuez tostada y chocolate amargo.",
    price: 12000,
    stock: 0,
    status: "soldout",
    gradient: ["#3E2615", "#1A0F08"],
    position: 4
  },
  %{
    name: "Torta de zanahoria",
    description:
      "Bizcocho de zanahoria con frosting de queso crema. Por encargo, 48 horas.",
    price: 22000,
    stock: 99,
    status: "oncommission",
    gradient: ["#D18C45", "#8C5A22"],
    position: 5
  },
  %{
    name: "Pack mini cupcakes",
    description: "6 cupcakes surtidos. Sabores rotativos.",
    price: 9500,
    stock: 2,
    status: "lowstock",
    gradient: ["#E8B4D2", "#B8748F"],
    position: 6
  }
]

# Wipe products + reseed deterministically each run.
Repo.delete_all(from p in Product, where: p.store_id == ^vero.id)

Enum.each(products_payload, fn payload ->
  variants = Map.get(payload, :variants, [])
  slots = Map.get(payload, :pickup_slots, [])

  attrs =
    payload
    |> Map.drop([:variants, :pickup_slots])
    |> Map.put(:store_id, vero.id)

  {:ok, product} =
    %Product{}
    |> Product.changeset(attrs)
    |> Repo.insert()

  Enum.each(variants, fn v ->
    %ProductVariant{}
    |> ProductVariant.changeset(Map.put(v, :product_id, product.id))
    |> Repo.insert!()
  end)

  Enum.each(slots, fn s ->
    %ProductPickupSlot{}
    |> ProductPickupSlot.changeset(Map.put(s, :product_id, product.id))
    |> Repo.insert!()
  end)
end)

Repo.delete_all(from r in Review, where: r.store_id == ^vero.id)

reviews = [
  %{
    author_name: "Camila Rojas",
    author_initials: "CR",
    rating: 5,
    text:
      "Las tortas de Vero son lo mejor del edificio. La de tres leches es para llorar.",
    placed_at: DateTime.utc_now() |> DateTime.add(-4, :day) |> DateTime.truncate(:second),
    product_name: "Tres leches de chocolate",
    reply: "Gracias Cami, te quiero ❤️"
  },
  %{
    author_name: "Joaquín Vera",
    author_initials: "JV",
    rating: 5,
    text:
      "Encargué para el cumple de mi señora. Pidió que pidiera otra al día siguiente jaja.",
    placed_at: DateTime.utc_now() |> DateTime.add(-9, :day) |> DateTime.truncate(:second),
    product_name: "Lemon pie clásico"
  },
  %{
    author_name: "María Pizarro",
    author_initials: "MP",
    rating: 4,
    text:
      "Las galletas estaban ricas pero un poco más blandas de lo que esperaba. Igual las pediría de nuevo.",
    placed_at: DateTime.utc_now() |> DateTime.add(-14, :day) |> DateTime.truncate(:second),
    product_name: "Pack 12 galletas chip"
  }
]

Enum.each(reviews, fn r ->
  %Review{}
  |> Review.changeset(Map.put(r, :store_id, vero.id))
  |> Repo.insert!()
end)

product_count = Repo.aggregate(from(p in Product, where: p.store_id == ^vero.id), :count)
review_count = Repo.aggregate(from(r in Review, where: r.store_id == ^vero.id), :count)
IO.puts("Seeded store '#{vero.slug}': #{product_count} products, #{review_count} reviews.")
