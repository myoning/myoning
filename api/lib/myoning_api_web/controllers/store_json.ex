defmodule MyoningApiWeb.StoreJSON do
  alias MyoningApi.Storefront.{Store, Product, ProductVariant, ProductPickupSlot, Review}

  def show(%{store: %Store{} = store}) do
    %{data: store_payload(store)}
  end

  def products(%{products: products}) do
    %{data: Enum.map(products, &product_payload/1)}
  end

  def reviews(%{reviews: reviews}) do
    %{data: Enum.map(reviews, &review_payload/1)}
  end

  defp store_payload(%Store{} = s) do
    %{
      id: s.id,
      slug: s.slug,
      name: s.name,
      emoji: s.emoji,
      description: s.description,
      city: s.city,
      building: s.building,
      whatsapp_phone: s.whatsapp_phone,
      rating: decimal_to_float(s.rating),
      review_count: s.review_count,
      sales_count: s.sales_count,
      years_active: s.years_active,
      bg_color: s.bg_color,
      is_paused: s.is_paused,
      leads_used: s.leads_used,
      leads_cap: s.leads_cap,
      opening_days: s.opening_days || [],
      pickup_hours: s.pickup_hours,
      policy: s.policy,
      bio: s.bio
    }
  end

  defp product_payload(%Product{} = p) do
    %{
      id: p.id,
      name: p.name,
      description: p.description,
      price: p.price,
      stock: p.stock,
      status: p.status,
      image_url: p.image_url,
      gradient: p.gradient || [],
      position: p.position,
      visible: p.visible,
      variants: variants(p.variants),
      pickup_slots: pickup_slots(p.pickup_slots)
    }
  end

  defp variants(%Ecto.Association.NotLoaded{}), do: []
  defp variants(list), do: Enum.map(list, &variant_payload/1)

  defp variant_payload(%ProductVariant{} = v) do
    %{
      id: v.id,
      name: v.name,
      price_delta: v.price_delta,
      is_default: v.is_default,
      in_stock: v.in_stock,
      position: v.position
    }
  end

  defp pickup_slots(%Ecto.Association.NotLoaded{}), do: []
  defp pickup_slots(list), do: Enum.map(list, &pickup_slot_payload/1)

  defp pickup_slot_payload(%ProductPickupSlot{} = s) do
    %{
      id: s.id,
      day_label: s.day_label,
      hours: s.hours,
      available: s.available,
      position: s.position
    }
  end

  defp review_payload(%Review{} = r) do
    %{
      id: r.id,
      author_name: r.author_name,
      author_initials: r.author_initials,
      rating: r.rating,
      text: r.text,
      placed_at: r.placed_at,
      product_name: r.product_name,
      reply: r.reply
    }
  end

  defp decimal_to_float(nil), do: 0.0
  defp decimal_to_float(%Decimal{} = d), do: Decimal.to_float(d)
  defp decimal_to_float(n) when is_number(n), do: n / 1
end
