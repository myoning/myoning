defmodule MyoningApi.Phone do
  @moduledoc """
  Single source of truth for phone normalization, Chile-first.

  Anywhere a human types a phone number (owner OTP login, a store's WhatsApp
  contact field, …) should funnel through `normalize/1` so the same number
  keys consistently no matter how the user typed it. Chilean mobiles are the
  overwhelmingly common case, so bare 9-digit numbers and old trunk-zero
  habits are assumed to be Chilean; anything already carrying a `+` is taken
  as explicit international input and left alone.
  """

  @doc """
  Normalize a phone string: strip whitespace/dashes/dots/parens, then infer
  the Chilean `+56` prefix for the common local input shapes.

    * already starts with `"+"` → left as-is (explicit international).
    * `9` + 8 digits (9 digits total, Chilean mobile) → prefixed with `"+56"`.
    * `56` + `9` + 8 digits (11 digits, no plus) → prefixed with `"+"`.
    * `0` + `9` + 8 digits (old trunk-zero habit) → the leading `0` is
      dropped and the rest prefixed with `"+56"`.
    * anything else → returned unchanged; validation downstream rejects it.
  """
  def normalize(phone) when is_binary(phone) do
    phone
    |> String.trim()
    |> String.replace(~r/[\s\-.()]+/, "")
    |> apply_chile_prefix()
  end

  @chilean_mobile ~r/^9\d{8}$/
  @chilean_mobile_with_cc ~r/^569\d{8}$/
  @chilean_mobile_trunk_zero ~r/^09\d{8}$/

  defp apply_chile_prefix("+" <> _ = phone), do: phone

  defp apply_chile_prefix(phone) when is_binary(phone) do
    cond do
      Regex.match?(@chilean_mobile, phone) -> "+56" <> phone
      Regex.match?(@chilean_mobile_with_cc, phone) -> "+" <> phone
      Regex.match?(@chilean_mobile_trunk_zero, phone) -> "+56" <> String.slice(phone, 1..-1//1)
      true -> phone
    end
  end
end
