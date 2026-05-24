defmodule MyoningApi.Storefront.Showcase do
  @moduledoc """
  Staging-only showcase seed — 10 diverse, realistic storefronts with
  photo-rich products for the demo at staging.myoning.com.

  Unlike `Scenarios`, which pins domain edge-cases, this module exists purely
  to make staging look advanced and lived-in: real es-CL bios, varied prices
  and statuses, and product photos hosted at
  `staging.myoning.com/uploads/<category>-<n>.jpg` (n in 1..5).

  Each store declares a `category` and a flat list of product attr maps; the
  image URL is derived per product from `category` + its index, so the j-th
  product of a `cake` store points at `cake-N.jpg` (N is rem(j, 5) + 1).

  Re-runnable: a builder is a no-op if its slug already exists. Slugs are
  stable so `purge_all/0` can target them precisely. Staging only — never
  run against production.
  """

  import Ecto.Query
  alias MyoningApi.Repo

  alias MyoningApi.Storefront.{
    Store,
    Product,
    ProductVariant,
    ProductPickupSlot,
    Review
  }

  @slugs ~w(vero cami jose ines eli mati soo tomas trinity loreto)

  @doc "Every showcase slug — used by the staging purge and sanity checks."
  def slugs, do: @slugs

  @doc "Insert the whole showcase. Idempotent: skips any slug that exists."
  def seed_all do
    [
      &vero/0,
      &cami/0,
      &jose/0,
      &ines/0,
      &eli/0,
      &mati/0,
      &soo/0,
      &tomas/0,
      &trinity/0,
      &loreto/0
    ]
    |> Enum.map(& &1.())
  end

  @doc "Delete every showcase store (children cascade via on_delete: :delete_all)."
  def purge_all do
    {count, _} = Repo.delete_all(from s in Store, where: s.slug in @slugs)
    count
  end

  # --- stores ------------------------------------------------------------

  def vero do
    ensure(
      "vero",
      %{
        name: "Las tortas de Vero",
        emoji: "🍰",
        description: "Tortas y postres por encargo, hechos en casa con ingredientes de verdad.",
        bio:
          "Hola, soy Vero. Hace seis años empecé vendiendo tortas a mis vecinas del piso 8 " <>
            "y hoy le horneo a todo el edificio. Cada torta se hace a pedido, sin premezclas.",
        city: "Providencia",
        building: "Edif. Los Cuentos",
        whatsapp_phone: "+56998765432",
        rating: dec("4.9"),
        review_count: 87,
        sales_count: 412,
        years_active: 6,
        bg_color: "#F5D7E3",
        opening_days: ~w(mar mie jue vie sab),
        pickup_hours: "Retiro 16:00–20:00",
        policy: "Encargos con 48 h de anticipación. Abono del 50% para reservar fecha."
      },
      products(
        "cake",
        [
          %{
            name: "Torta de chocolate y frambuesa",
            description: "Bizcocho de cacao, ganache y frambuesas frescas. 12 porciones.",
            price: 24_000,
            status: "available",
            stock: 5,
            gradient: ["#7B3F00", "#C96A8B"]
          },
          %{
            name: "Cheesecake de maracuyá",
            description: "Base de galleta, crema de queso y salsa de maracuyá natural.",
            price: 19_000,
            status: "available",
            stock: 8,
            gradient: ["#F6C453", "#F08A5D"]
          },
          %{
            name: "Torta tres leches",
            description: "Clásica, bien empapada, con merengue tostado. 10 porciones.",
            price: 21_000,
            status: "lowstock",
            stock: 2,
            gradient: ["#FBE7C6", "#E8B86D"]
          },
          %{
            name: "Pie de limón",
            description: "Masa de mantequilla, curd de limón de Pica y merengue suizo.",
            price: 16_000,
            status: "available",
            stock: 6,
            gradient: ["#FFF3B0", "#9ED2C6"]
          },
          %{
            name: "Torta personalizada de cumpleaños",
            description: "Diseño a tu gusto, sabor y mensaje a elección. Cotiza por WhatsApp.",
            price: 28_000,
            status: "oncommission",
            stock: 0,
            gradient: ["#D8A7CA", "#F5D7E3"]
          }
        ],
        fn p, "Torta de chocolate y frambuesa" ->
          variant(p, %{name: "12 porciones", is_default: true, position: 1})
          variant(p, %{name: "18 porciones", price_delta: 9_000, position: 2})
          variant(p, %{name: "24 porciones", price_delta: 18_000, in_stock: false, position: 3})
          slot(p, %{day_label: "Vie 29 may", hours: "17:00–19:00", position: 1})
          slot(p, %{day_label: "Sáb 30 may", hours: "11:00–13:00", position: 2})
          slot(p, %{day_label: "Dom 31 may", hours: "12:00–14:00", available: false, position: 3})
        end
      ),
      reviews: [
        %{author_name: "Camila Rojas", author_initials: "CR", rating: 5, text: "La torta de chocolate es increíble, se acabó en minutos.", reply: "¡Gracias Cami! 🍫", days_ago: 5},
        %{author_name: "Joaquín Vera", author_initials: "JV", rating: 5, text: "Pedí el cheesecake para un cumpleaños y todos preguntaron de dónde era.", days_ago: 12},
        %{author_name: "María Pizarro", author_initials: "MP", rating: 4, text: "Muy rica, llegó justo a la hora acordada.", days_ago: 20}
      ]
    )
  end

  def cami do
    ensure(
      "cami",
      %{
        name: "Galletas de Cami",
        emoji: "🍪",
        description: "Galletas artesanales horneadas el mismo día de la entrega.",
        bio:
          "Soy Cami, vivo en la torta B y hago galletas desde la pandemia. Todo es de a poco, " <>
            "en mi horno de casa, así que cada caja sale crujiente y recién hecha.",
        city: "Ñuñoa",
        building: "Torre B",
        whatsapp_phone: "+56987651234",
        rating: dec("4.8"),
        review_count: 54,
        sales_count: 268,
        years_active: 4,
        bg_color: "#F3E3C3",
        opening_days: ~w(lun mie vie sab),
        pickup_hours: "Retiro 15:00–19:00",
        policy: "Pedidos por caja de 6 o 12. Avisar el día anterior."
      },
      products("cookies", [
        %{
          name: "Galletas con chips de chocolate",
          description: "Caja de 6. Doradas por fuera, suaves al centro.",
          price: 6_500,
          status: "available",
          stock: 20,
          gradient: ["#C68642", "#5C3A21"]
        },
        %{
          name: "Alfajores de maicena",
          description: "Rellenos de manjar y rebozados en coco. Caja de 6.",
          price: 7_500,
          status: "available",
          stock: 15,
          gradient: ["#F1D9B5", "#D9A066"]
        },
        %{
          name: "Galletas de avena y pasas",
          description: "Sin azúcar refinada, endulzadas con plátano. Caja de 6.",
          price: 7_000,
          status: "lowstock",
          stock: 3,
          gradient: ["#E6C68A", "#A9743F"]
        },
        %{
          name: "Cookies de doble chocolate",
          description: "Masa de cacao con trozos de chocolate blanco. Caja de 6.",
          price: 8_000,
          status: "available",
          stock: 12,
          gradient: ["#4A2C2A", "#9B6A4F"]
        },
        %{
          name: "Caja mixta degustación",
          description: "12 galletas surtidas de todos los sabores. Ideal para regalo.",
          price: 13_500,
          status: "soldout",
          stock: 0,
          gradient: ["#E8C39E", "#7B4B2A"]
        }
      ]),
      reviews: [
        %{author_name: "Fernanda Soto", author_initials: "FS", rating: 5, text: "Los alfajores son adictivos, ya pedí tres veces.", reply: "¡Gracias! 🤎", days_ago: 7},
        %{author_name: "Diego Lillo", author_initials: "DL", rating: 5, text: "Llegaron recién hechas, todavía tibias.", days_ago: 15}
      ]
    )
  end

  def jose do
    ensure(
      "jose",
      %{
        name: "Pan de Jose",
        emoji: "🍞",
        description: "Pan de masa madre con fermentación lenta de 24 horas.",
        bio:
          "Soy José. Mantengo mi masa madre viva hace tres años y horneo dos veces por semana. " <>
            "Es pan de verdad: harina, agua, sal y tiempo. Nada más.",
        city: "Maipú",
        building: "Cond. El Trigal",
        whatsapp_phone: "+56976543210",
        rating: dec("4.9"),
        review_count: 41,
        sales_count: 190,
        years_active: 3,
        bg_color: "#EAD7B7",
        opening_days: ~w(mie sab),
        pickup_hours: "Retiro 09:00–12:00",
        policy: "Reservar antes del martes y viernes. La hornada es limitada."
      },
      products("bread", [
        %{
          name: "Hogaza de masa madre",
          description: "Corteza crujiente y miga alveolada. Aprox. 800 g.",
          price: 6_000,
          status: "available",
          stock: 18,
          gradient: ["#C8A165", "#6F4E2E"]
        },
        %{
          name: "Pan integral de centeno",
          description: "100% centeno, denso y aromático. Aprox. 700 g.",
          price: 6_500,
          status: "available",
          stock: 10,
          gradient: ["#A9743F", "#5C3A21"]
        },
        %{
          name: "Baguette artesanal",
          description: "Fermentación lenta, ideal para acompañar. Unidad.",
          price: 3_500,
          status: "lowstock",
          stock: 4,
          gradient: ["#E4C590", "#B07D47"]
        },
        %{
          name: "Pan de nuez y arándanos",
          description: "Masa madre con nueces y arándanos secos. Aprox. 750 g.",
          price: 8_500,
          status: "available",
          stock: 7,
          gradient: ["#9B6A4F", "#3F2A1E"]
        },
        %{
          name: "Focaccia de romero",
          description: "Esponjosa, con aceite de oliva y romero fresco. Bandeja mediana.",
          price: 7_000,
          status: "soldout",
          stock: 0,
          gradient: ["#E8C39E", "#8A9A5B"]
        }
      ]),
      reviews: [
        %{author_name: "Paula Henríquez", author_initials: "PH", rating: 5, text: "El mejor pan de masa madre que he probado en Maipú.", reply: "¡Gracias Paula! 🍞", days_ago: 3},
        %{author_name: "Rodrigo Maza", author_initials: "RM", rating: 5, text: "La hogaza dura crujiente varios días. Excelente.", days_ago: 10}
      ]
    )
  end

  def ines do
    ensure(
      "ines",
      %{
        name: "Sushi de Inés",
        emoji: "🍣",
        description: "Rolls y handrolls preparados al momento del pedido.",
        bio:
          "Hola, soy Inés. Aprendí sushi trabajando años en un restorán y ahora cocino desde " <>
            "mi depto en Las Condes. Todo se arma fresco cuando me escribes, nada congelado.",
        city: "Las Condes",
        building: "Edif. Mirador",
        whatsapp_phone: "+56965432109",
        rating: dec("4.7"),
        review_count: 63,
        sales_count: 305,
        years_active: 5,
        bg_color: "#D8E8E0",
        opening_days: ~w(jue vie sab dom),
        pickup_hours: "Retiro 19:00–22:00",
        policy: "Pedidos hasta las 18:00 del mismo día. Pago al retirar."
      },
      products(
        "sushi",
        [
          %{
            name: "Roll California (10 cortes)",
            description: "Kanikama, palta y pepino, cubierto en sésamo.",
            price: 7_500,
            status: "available",
            stock: 14,
            gradient: ["#9ED2C6", "#3B6978"]
          },
          %{
            name: "Roll furai de salmón (10 cortes)",
            description: "Salmón apanado, queso crema y cebollín. Apanado crujiente.",
            price: 8_900,
            status: "available",
            stock: 11,
            gradient: ["#F6A192", "#C44536"]
          },
          %{
            name: "Tabla mixta (40 cortes)",
            description: "Cuatro variedades surtidas. Ideal para compartir entre 3-4.",
            price: 26_000,
            status: "available",
            stock: 6,
            gradient: ["#3B6978", "#0B3954"]
          },
          %{
            name: "Handroll de camarón",
            description: "Cono de alga con camarón, palta y salsa spicy. Unidad.",
            price: 4_500,
            status: "lowstock",
            stock: 3,
            gradient: ["#F6C453", "#E07A5F"]
          },
          %{
            name: "Roll vegetariano (10 cortes)",
            description: "Palta, pepino, zanahoria y queso crema.",
            price: 6_900,
            status: "oncommission",
            stock: 0,
            gradient: ["#A8D5BA", "#557A46"]
          }
        ],
        fn p, "Tabla mixta (40 cortes)" ->
          variant(p, %{name: "40 cortes", is_default: true, position: 1})
          variant(p, %{name: "60 cortes", price_delta: 12_000, position: 2})
          variant(p, %{name: "Sin palta", position: 3})
          slot(p, %{day_label: "Vie 29 may", hours: "20:00–21:00", position: 1})
          slot(p, %{day_label: "Sáb 30 may", hours: "20:00–21:00", position: 2})
          slot(p, %{day_label: "Sáb 30 may", hours: "21:00–22:00", available: false, position: 3})
        end
      ),
      reviews: [
        %{author_name: "Valentina Reyes", author_initials: "VR", rating: 5, text: "El furai de salmón quedó crujiente y caliente. Top.", reply: "¡Gracias Vale! 🍣", days_ago: 4},
        %{author_name: "Tomás Aguirre", author_initials: "TA", rating: 4, text: "Muy bueno, aunque me gustaría más salsa spicy.", days_ago: 11}
      ]
    )
  end

  def eli do
    ensure(
      "eli",
      %{
        name: "Empanadas Tía Eli",
        emoji: "🥟",
        description: "Empanadas chilenas al horno, masa hecha a mano.",
        bio:
          "Soy la Tía Eli. Llevo toda la vida haciendo empanadas y mis vecinos de Macul son mis " <>
            "clientes fieles. Pino jugoso, masa delgada y siempre al horno, nunca fritas.",
        city: "Macul",
        building: "Pasaje Las Lilas",
        whatsapp_phone: "+56954321098",
        rating: dec("4.9"),
        review_count: 112,
        sales_count: 580,
        years_active: 8,
        bg_color: "#F2DCC0",
        opening_days: ~w(vie sab dom),
        pickup_hours: "Retiro 12:00–15:00",
        policy: "Mínimo 6 empanadas por pedido. Encargar el día anterior."
      },
      products("empanada", [
        %{
          name: "Empanada de pino",
          description: "Carne picada a cuchillo, cebolla, huevo, aceituna y pasa. Unidad.",
          price: 2_800,
          status: "available",
          stock: 60,
          gradient: ["#D9A066", "#8A5A2B"]
        },
        %{
          name: "Empanada de queso",
          description: "Rellena de quesillo fundido. Al horno. Unidad.",
          price: 2_500,
          status: "available",
          stock: 45,
          gradient: ["#F1D9B5", "#C8A165"]
        },
        %{
          name: "Empanada de pino picante",
          description: "El pino clásico con un toque de ají de color. Unidad.",
          price: 2_800,
          status: "lowstock",
          stock: 5,
          gradient: ["#E07A5F", "#9B3A26"]
        },
        %{
          name: "Empanada de champiñón y queso",
          description: "Champiñones salteados con quesillo. Vegetariana. Unidad.",
          price: 3_000,
          status: "available",
          stock: 22,
          gradient: ["#A9743F", "#5C3A21"]
        },
        %{
          name: "Docena surtida",
          description: "12 empanadas a elección entre pino, queso y champiñón.",
          price: 30_000,
          status: "available",
          stock: 8,
          gradient: ["#E8C39E", "#7B4B2A"]
        },
        %{
          name: "Empanada de mariscos",
          description: "Edición de temporada: pulpo, camarón y queso. Unidad.",
          price: 4_200,
          status: "soldout",
          stock: 0,
          gradient: ["#9ED2C6", "#3B6978"]
        }
      ]),
      reviews: [
        %{author_name: "Carla Núñez", author_initials: "CN", rating: 5, text: "Las mejores empanadas de Macul, sin discusión.", reply: "¡Gracias mijita! 🥟", days_ago: 2},
        %{author_name: "Sebastián Ruiz", author_initials: "SR", rating: 5, text: "El pino es jugoso y la masa perfecta.", days_ago: 8},
        %{author_name: "Andrea Fuentes", author_initials: "AF", rating: 5, text: "Pedí una docena para el 18 y volaron.", days_ago: 19}
      ]
    )
  end

  def mati do
    ensure(
      "mati",
      %{
        name: "Mermeladas Mati",
        emoji: "🍓",
        description: "Mermeladas caseras con fruta de estación y poca azúcar.",
        bio:
          "Soy Mati. Hago mermeladas en ollas chicas para que la fruta mande, no el azúcar. " <>
            "Compro en la feria de La Reina y cocino apenas llego. Frascos de 250 g.",
        city: "La Reina",
        building: "Villa Los Aromos",
        whatsapp_phone: "+56943210987",
        rating: dec("4.8"),
        review_count: 38,
        sales_count: 156,
        years_active: 3,
        bg_color: "#F6D6D0",
        opening_days: ~w(mar jue sab),
        pickup_hours: "Retiro 11:00–18:00",
        policy: "Frascos retornables con $500 de descuento al devolverlos."
      },
      products("jam", [
        %{
          name: "Mermelada de frutilla",
          description: "Frutilla de temporada, trozos enteros. Frasco 250 g.",
          price: 4_500,
          status: "available",
          stock: 24,
          gradient: ["#E0566B", "#9B3A4D"]
        },
        %{
          name: "Mermelada de frambuesa",
          description: "Intensa y un poco ácida. Sin colorantes. Frasco 250 g.",
          price: 5_200,
          status: "available",
          stock: 18,
          gradient: ["#C44569", "#6D213C"]
        },
        %{
          name: "Mermelada de naranja amarga",
          description: "Estilo inglés, con tiras de cáscara. Frasco 250 g.",
          price: 4_800,
          status: "lowstock",
          stock: 4,
          gradient: ["#F6A192", "#E07A5F"]
        },
        %{
          name: "Mermelada de mora silvestre",
          description: "Mora de la precordillera, edición limitada. Frasco 250 g.",
          price: 5_500,
          status: "oncommission",
          stock: 0,
          gradient: ["#7B3F61", "#3A1E2E"]
        },
        %{
          name: "Pack degustación (3 frascos)",
          description: "Tres sabores a elección en frascos de 120 g.",
          price: 11_000,
          status: "available",
          stock: 9,
          gradient: ["#F6D6D0", "#C44569"]
        }
      ]),
      reviews: [
        %{author_name: "Isidora Pérez", author_initials: "IP", rating: 5, text: "La de frambuesa sabe a fruta de verdad, no a azúcar.", reply: "¡Gracias! 🍇", days_ago: 6},
        %{author_name: "Matías Vidal", author_initials: "MV", rating: 4, text: "Muy ricas, ojalá tuvieran frascos más grandes.", days_ago: 14}
      ]
    )
  end

  def soo do
    ensure(
      "soo",
      %{
        name: "Comida coreana Soo",
        emoji: "🍱",
        description: "Platos coreanos caseros listos para calentar y servir.",
        bio:
          "Soy Soo, vivo en Providencia y cocino la comida con la que crecí. Kimchi fermentado " <>
            "en casa, bibimbap y bulgogi en porciones para llevar. Todo se prepara por encargo.",
        city: "Providencia",
        building: "Edif. Pedro de Valdivia",
        whatsapp_phone: "+56932109876",
        rating: dec("4.9"),
        review_count: 49,
        sales_count: 221,
        years_active: 4,
        bg_color: "#E8D5C4",
        opening_days: ~w(mie jue vie sab),
        pickup_hours: "Retiro 18:00–21:00",
        policy: "Encargos con un día de anticipación. Envases aptos para microondas."
      },
      products(
        "koreanfood",
        [
          %{
            name: "Bibimbap de res",
            description: "Arroz, verduras salteadas, huevo y bulgogi. Salsa gochujang aparte.",
            price: 9_500,
            status: "available",
            stock: 12,
            gradient: ["#E07A5F", "#3D405B"]
          },
          %{
            name: "Bulgogi (porción)",
            description: "Tira de res marinada en soya, pera y sésamo. 300 g.",
            price: 11_000,
            status: "available",
            stock: 9,
            gradient: ["#8A5A2B", "#3A2417"]
          },
          %{
            name: "Kimchi casero",
            description: "Repollo fermentado, picante medio. Frasco 400 g.",
            price: 6_500,
            status: "lowstock",
            stock: 3,
            gradient: ["#C44536", "#6D213C"]
          },
          %{
            name: "Japchae",
            description: "Fideos de batata salteados con verduras y carne. Porción.",
            price: 8_500,
            status: "available",
            stock: 10,
            gradient: ["#3D405B", "#81B29A"]
          },
          %{
            name: "Mandu (dumplings, 8 u.)",
            description: "Empanaditas al vapor rellenas de cerdo y verdura.",
            price: 7_000,
            status: "soldout",
            stock: 0,
            gradient: ["#F2CC8F", "#A9743F"]
          }
        ],
        fn p, "Bibimbap de res" ->
          variant(p, %{name: "Normal", is_default: true, position: 1})
          variant(p, %{name: "Doble proteína", price_delta: 3_500, position: 2})
          variant(p, %{name: "Vegetariano (tofu)", price_delta: -1_000, position: 3})
          slot(p, %{day_label: "Jue 28 may", hours: "19:00–20:00", position: 1})
          slot(p, %{day_label: "Vie 29 may", hours: "19:00–20:00", position: 2})
          slot(p, %{day_label: "Sáb 30 may", hours: "20:00–21:00", available: false, position: 3})
        end
      ),
      reviews: [
        %{author_name: "Francisca León", author_initials: "FL", rating: 5, text: "El kimchi es el más auténtico que he encontrado en Santiago.", reply: "감사합니다 🙏", days_ago: 5},
        %{author_name: "Nicolás Pino", author_initials: "NP", rating: 5, text: "El bibimbap llega perfecto para calentar. Generoso.", days_ago: 13}
      ]
    )
  end

  def tomas do
    ensure(
      "tomas",
      %{
        name: "Café de Tomás",
        emoji: "☕",
        description: "Café de especialidad, grano de origen tostado en lotes pequeños.",
        bio:
          "Soy Tomás. Tuesto café de origen único en lotes chicos cada semana para que llegue " <>
            "fresco a tu casa en Ñuñoa. Molido a tu medida o en grano. Notas de cata en cada bolsa.",
        city: "Ñuñoa",
        building: "Edif. Plaza Ñuñoa",
        whatsapp_phone: "+56921098765",
        rating: dec("4.9"),
        review_count: 71,
        sales_count: 340,
        years_active: 5,
        bg_color: "#D8C3A5",
        opening_days: ~w(lun mar mie jue vie),
        pickup_hours: "Retiro 10:00–19:00",
        policy: "Tostado bajo pedido cada lunes. Despacho el martes."
      },
      products(
        "coffee",
        [
          %{
            name: "Etiopía Yirgacheffe 250 g",
            description: "Lavado. Notas a jazmín, durazno y té negro. Tueste claro.",
            price: 9_800,
            status: "available",
            stock: 16,
            gradient: ["#6F4E2E", "#2E1C0F"]
          },
          %{
            name: "Colombia Huila 250 g",
            description: "Honey. Caramelo, panela y naranja. Tueste medio.",
            price: 8_900,
            status: "available",
            stock: 20,
            gradient: ["#8A5A2B", "#3A2417"]
          },
          %{
            name: "Brasil Cerrado 250 g",
            description: "Natural. Chocolate, maní y baja acidez. Ideal espresso.",
            price: 8_500,
            status: "lowstock",
            stock: 4,
            gradient: ["#5C3A21", "#2E1C0F"]
          },
          %{
            name: "Blend Casa 1 kg",
            description: "Mezcla equilibrada para el día a día. Tueste medio.",
            price: 24_000,
            status: "available",
            stock: 7,
            gradient: ["#A9743F", "#4A2C2A"]
          },
          %{
            name: "Geisha Panamá 100 g",
            description: "Edición limitada. Floral y delicado. Lote único.",
            price: 18_000,
            status: "oncommission",
            stock: 0,
            gradient: ["#C8A165", "#6F4E2E"]
          }
        ],
        fn p, "Blend Casa 1 kg" ->
          variant(p, %{name: "En grano", is_default: true, position: 1})
          variant(p, %{name: "Molido para filtro", position: 2})
          variant(p, %{name: "Molido para espresso", position: 3})
          variant(p, %{name: "Molido para prensa francesa", position: 4})
          slot(p, %{day_label: "Mar 27 may", hours: "10:00–13:00", position: 1})
          slot(p, %{day_label: "Mié 28 may", hours: "15:00–18:00", position: 2})
        end
      ),
      reviews: [
        %{author_name: "Antonia Salas", author_initials: "AS", rating: 5, text: "El Etiopía es una maravilla, se nota recién tostado.", reply: "¡Gracias Antonia! ☕", days_ago: 3},
        %{author_name: "Felipe Carrasco", author_initials: "FC", rating: 5, text: "Pido el blend todas las semanas. Consistente y rico.", days_ago: 9}
      ]
    )
  end

  def trinity do
    ensure(
      "trinity",
      %{
        name: "Plantas Trinity",
        emoji: "🪴",
        description: "Plantas de interior cultivadas y aclimatadas en depto.",
        bio:
          "Soy Trinity. Propago y cuido plantas de interior en mi departamento luminoso de " <>
            "Providencia. Te las entrego ya aclimatadas y con una guía de cuidados para que no falle.",
        city: "Providencia",
        building: "Edif. Bellavista",
        whatsapp_phone: "+56910987654",
        rating: dec("4.8"),
        review_count: 33,
        sales_count: 124,
        years_active: 2,
        bg_color: "#CDE3C8",
        opening_days: ~w(mar jue sab dom),
        pickup_hours: "Retiro 11:00–17:00",
        policy: "Incluye guía de cuidados. Cambio si la planta llega dañada."
      },
      products("houseplant", [
        %{
          name: "Pothos en matera de greda",
          description: "Fácil de cuidar, ideal para principiantes. Matera 12 cm.",
          price: 8_000,
          status: "available",
          stock: 14,
          gradient: ["#81B29A", "#3D5A45"]
        },
        %{
          name: "Monstera deliciosa joven",
          description: "Tres hojas fenestradas. En matera de cultivo 14 cm.",
          price: 15_000,
          status: "available",
          stock: 6,
          gradient: ["#557A46", "#2E4327"]
        },
        %{
          name: "Suculentas surtidas (set de 3)",
          description: "Tres variedades en materas de greda 8 cm.",
          price: 9_500,
          status: "lowstock",
          stock: 3,
          gradient: ["#A8D5BA", "#6B8E5A"]
        },
        %{
          name: "Helecho de Boston colgante",
          description: "Frondoso, en matera colgante. Le gusta la humedad.",
          price: 12_000,
          status: "available",
          stock: 8,
          gradient: ["#6B8E5A", "#2E4327"]
        },
        %{
          name: "Calathea ornata",
          description: "Hojas rayadas en rosa. Edición de temporada.",
          price: 14_000,
          status: "soldout",
          stock: 0,
          gradient: ["#81B29A", "#C44569"]
        }
      ]),
      reviews: [
        %{author_name: "Javiera Mella", author_initials: "JM", rating: 5, text: "Mi monstera llegó preciosa y con instrucciones súper claras.", reply: "¡Gracias Javi! 🪴", days_ago: 4},
        %{author_name: "Cristóbal Díaz", author_initials: "CD", rating: 5, text: "El pothos se ve sanísimo, lleva semanas perfecto.", days_ago: 16}
      ]
    )
  end

  def loreto do
    ensure(
      "loreto",
      %{
        name: "Velas artesanales Loreto",
        emoji: "🕯️",
        description: "Velas de cera de soya con aromas naturales, vertidas a mano.",
        bio:
          "Soy Loreto. Hago velas de cera de soya 100% vegetal, vertidas a mano en Las Condes. " <>
            "Aromas de aceites esenciales, mechas de algodón y vasos reutilizables.",
        city: "Las Condes",
        building: "Edif. El Bosque",
        whatsapp_phone: "+56909876543",
        rating: dec("4.9"),
        review_count: 46,
        sales_count: 198,
        years_active: 3,
        bg_color: "#EFE3D0",
        opening_days: ~w(lun mie vie sab),
        pickup_hours: "Retiro 10:00–18:00",
        policy: "Personalización de aroma y etiqueta para regalos y eventos."
      },
      products(
        "candle",
        [
          %{
            name: "Vela de lavanda 200 g",
            description: "Cera de soya y aceite esencial de lavanda. ~40 h de duración.",
            price: 8_500,
            status: "available",
            stock: 22,
            gradient: ["#B5A8D6", "#5E548E"]
          },
          %{
            name: "Vela de vainilla y sándalo 200 g",
            description: "Cálida y envolvente. Vaso de vidrio reutilizable.",
            price: 8_500,
            status: "available",
            stock: 18,
            gradient: ["#E8C39E", "#8A5A2B"]
          },
          %{
            name: "Vela cítrica de toronja 200 g",
            description: "Fresca y energizante. Ideal para espacios de trabajo.",
            price: 8_000,
            status: "lowstock",
            stock: 5,
            gradient: ["#F6C453", "#E07A5F"]
          },
          %{
            name: "Set de 3 velas de té",
            description: "Tres aromas pequeños para probar. Caja de regalo.",
            price: 6_000,
            status: "available",
            stock: 15,
            gradient: ["#EFE3D0", "#C8A165"]
          },
          %{
            name: "Vela personalizada para evento",
            description: "Aroma, color y etiqueta a tu elección. Pedido mínimo 10 u.",
            price: 7_500,
            status: "oncommission",
            stock: 0,
            gradient: ["#D6C6E1", "#7B6CA3"]
          }
        ],
        fn p, "Vela de lavanda 200 g" ->
          variant(p, %{name: "200 g", is_default: true, position: 1})
          variant(p, %{name: "350 g", price_delta: 4_000, position: 2})
          variant(p, %{name: "Recarga (sin vaso)", price_delta: -2_000, position: 3})
          slot(p, %{day_label: "Lun 26 may", hours: "10:00–13:00", position: 1})
          slot(p, %{day_label: "Mié 28 may", hours: "15:00–18:00", position: 2})
          slot(p, %{day_label: "Vie 30 may", hours: "10:00–13:00", available: false, position: 3})
        end
      ),
      reviews: [
        %{author_name: "Macarena Tapia", author_initials: "MT", rating: 5, text: "La de lavanda perfuma toda la pieza y dura muchísimo.", reply: "¡Gracias Maca! 🕯️", days_ago: 6},
        %{author_name: "Ignacio Bravo", author_initials: "IB", rating: 5, text: "Encargué velas personalizadas para un matrimonio. Impecables.", days_ago: 21}
      ]
    )
  end

  # --- inserts -----------------------------------------------------------

  # Insert a store (plus children) iff its slug is free. `attrs` is the store
  # changeset map (slug is injected here). `product_specs` is a list of
  # `{attrs, image_url}` tuples produced by `products/3`; `opts[:reviews]` is
  # an optional list of review attr maps.
  defp ensure(slug, attrs, product_specs \\ [], opts \\ []) do
    case Repo.get_by(Store, slug: slug) do
      nil ->
        store =
          %Store{}
          |> Store.changeset(Map.put(attrs, :slug, slug))
          |> Repo.insert!()

        Enum.each(product_specs, fn {p_attrs, children_fun} ->
          p = product(store, p_attrs)
          # children_fun pattern-matches specific product names to attach
          # variants/pickup slots; the rest don't match — treat as no-op.
          try do
            children_fun.(p, p_attrs.name)
          rescue
            FunctionClauseError -> :ok
          end
        end)

        opts
        |> Keyword.get(:reviews, [])
        |> Enum.each(&review(store, &1))

        store

      existing ->
        existing
    end
  end

  # Turn a category + a flat list of product attr maps into a list of
  # `{attrs_with_image_and_position, children_fun}` tuples. The j-th product
  # (0-based) gets `image_url: ".../<category>-#{rem(j, 5) + 1}.jpg"` and
  # `position: j + 1`. `children_fun` runs after the product inserts; it
  # defaults to a no-op and receives `(product, product_name)`.
  defp products(category, attrs_list, children_fun \\ fn _p, _name -> :ok end) do
    attrs_list
    |> Enum.with_index()
    |> Enum.map(fn {attrs, j} ->
      attrs =
        attrs
        |> Map.put(:image_url, "https://staging.myoning.com/uploads/#{category}-#{rem(j, 5) + 1}.jpg")
        |> Map.put(:position, j + 1)

      {attrs, children_fun}
    end)
  end

  defp product(store, attrs) do
    %Product{}
    |> Product.changeset(Map.put(attrs, :store_id, store.id))
    |> Repo.insert!()
  end

  defp variant(product, attrs) do
    %ProductVariant{}
    |> ProductVariant.changeset(Map.put(attrs, :product_id, product.id))
    |> Repo.insert!()
  end

  defp slot(product, attrs) do
    %ProductPickupSlot{}
    |> ProductPickupSlot.changeset(Map.put(attrs, :product_id, product.id))
    |> Repo.insert!()
  end

  defp review(store, attrs) do
    {days_ago, attrs} = Map.pop(attrs, :days_ago, 1)

    placed_at =
      DateTime.utc_now() |> DateTime.add(-days_ago, :day) |> DateTime.truncate(:second)

    %Review{}
    |> Review.changeset(attrs |> Map.put(:store_id, store.id) |> Map.put(:placed_at, placed_at))
    |> Repo.insert!()
  end

  defp dec(s), do: Decimal.new(s)
end
