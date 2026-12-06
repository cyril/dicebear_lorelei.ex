defmodule DicebearLorelei.Options do
  @moduledoc false

  # Option schema of @dicebear/core and @dicebear/lorelei (schema.js), with
  # snake_case keys and variants as atoms.
  #
  # Everything that reaches the SVG output is checked here: integers within
  # fixed ranges, known variants, and colors that are either six hexadecimal
  # digits or "transparent". No value therefore needs XML escaping.

  numbered = fn range ->
    for n <- range, do: :"variant#{String.pad_leading(Integer.to_string(n), 2, "0")}"
  end

  # The order is the one of the upstream schema: variants are picked by index.
  @variants %{
    hair: numbered.(48..1//-1),
    head: numbered.(4..1//-1),
    eyes: numbered.(24..1//-1),
    eyebrows: numbered.(13..1//-1),
    mouth:
      ~w(happy01 happy02 happy03 happy04 happy05 happy06 happy07 happy08 happy18 happy09 happy10
         happy11 happy12 happy13 happy14 happy17 happy15 happy16 sad01 sad02 sad03 sad04 sad05
         sad06 sad07 sad08 sad09)a,
    nose: numbered.(1..6),
    glasses: numbered.(1..5),
    beard: numbered.(1..2),
    earrings: numbered.(1..3),
    freckles: numbered.(1..1),
    hair_accessories: [:flowers]
  }

  @ranges %{
    rotate: 0..360,
    scale: 0..200,
    radius: 0..50,
    translate_x: -100..100,
    translate_y: -100..100,
    beard_probability: 0..100,
    earrings_probability: 0..100,
    freckles_probability: 0..100,
    glasses_probability: 0..100,
    hair_accessories_probability: 0..100
  }

  @background_types ["solid", "gradientLinear"]

  @defaults Map.merge(
              Map.new(@variants, fn {key, variants} -> {key, List.to_tuple(variants)} end),
              %{
                flip: false,
                rotate: 0,
                scale: 100,
                radius: 0,
                size: nil,
                background_color: {},
                background_type: {"solid"},
                background_rotation: {0, 360},
                translate_x: 0,
                translate_y: 0,
                clip: true,
                beard_probability: 5,
                earrings_probability: 10,
                freckles_probability: 5,
                glasses_probability: 10,
                hair_accessories_probability: 5,
                earrings_color: {"000000"},
                eyebrows_color: {"000000"},
                eyes_color: {"000000"},
                freckles_color: {"000000"},
                glasses_color: {"000000"},
                hair_accessories_color: {"000000"},
                hair_color: {"000000"},
                mouth_color: {"000000"},
                nose_color: {"000000"},
                skin_color: {"ffffff"}
              }
            )

  @colors ~w(background_color earrings_color eyebrows_color eyes_color freckles_color
              glasses_color hair_accessories_color hair_color mouth_color nose_color skin_color)a

  @spec defaults() :: map()
  def defaults, do: @defaults

  @doc """
  Checks a keyword list of options and merges it into the defaults.

  Lists are returned as tuples. Raises `ArgumentError` on the first invalid
  option.
  """
  @spec validate!(keyword()) :: map()
  def validate!(opts) do
    unless Keyword.keyword?(opts) do
      raise ArgumentError, "invalid options, expected a keyword list, got: #{inspect(opts)}"
    end

    Enum.reduce(opts, @defaults, fn
      {key, value}, acc when is_map_key(acc, key) ->
        %{acc | key => validate!(key, value)}

      {key, _value}, acc ->
        raise ArgumentError,
              "unknown option #{inspect(key)}, valid options: #{inspect(Enum.sort(Map.keys(acc)))}"
    end)
  end

  defp validate!(key, value) when key in [:flip, :clip] do
    if is_boolean(value) do
      value
    else
      raise ArgumentError, "invalid #{inspect(key)}, expected a boolean, got: #{inspect(value)}"
    end
  end

  defp validate!(:size, value) do
    if is_nil(value) or (is_integer(value) and value >= 1) do
      value
    else
      raise ArgumentError,
            "invalid :size, expected nil or a positive integer, got: #{inspect(value)}"
    end
  end

  defp validate!(key, value) when is_map_key(@ranges, key) do
    range = Map.fetch!(@ranges, key)

    if is_integer(value) and value in range do
      value
    else
      raise ArgumentError,
            "invalid #{inspect(key)}, expected an integer in #{inspect(range)}, " <>
              "got: #{inspect(value)}"
    end
  end

  defp validate!(key, value) when is_map_key(@variants, key) do
    variants = Map.fetch!(@variants, key)

    if value == [] do
      raise ArgumentError, "invalid #{inspect(key)}, list must not be empty"
    end

    to_tuple!(key, value, "one of #{inspect(variants)}", &(&1 in variants))
  end

  defp validate!(key, value) when key in @colors do
    to_tuple!(key, value, ~s(a 6-digit hex color such as "FF00AA", or "transparent"), &color?/1)
  end

  defp validate!(:background_type, value) do
    to_tuple!(
      :background_type,
      value,
      ~s("solid" or "gradientLinear"),
      &(&1 in @background_types)
    )
  end

  defp validate!(:background_rotation, value) do
    to_tuple!(
      :background_rotation,
      value,
      "an integer in -360..360",
      &(is_integer(&1) and &1 in -360..360)
    )
  end

  defp to_tuple!(key, value, expected, valid?) do
    unless is_list(value) and not List.improper?(value) do
      raise ArgumentError, "invalid #{inspect(key)}, expected a list, got: #{inspect(value)}"
    end

    Enum.each(value, fn item ->
      unless valid?.(item) do
        raise ArgumentError,
              "invalid #{inspect(key)} element #{inspect(item)}, expected #{expected}"
      end
    end)

    List.to_tuple(value)
  end

  defp color?("transparent"), do: true

  defp color?(value) do
    is_binary(value) and byte_size(value) == 6 and
      match?({:ok, _rgb}, Base.decode16(value, case: :mixed))
  end
end
