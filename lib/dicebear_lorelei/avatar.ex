defmodule DicebearLorelei.Avatar do
  @moduledoc false

  # Port of `createAvatar` (@dicebear/core, lib/core.js) specialised for the
  # Lorelei style (@dicebear/lorelei, lib/index.js). The order of the calls to
  # the generator is the one of upstream and must not change.

  alias DicebearLorelei.Components
  alias DicebearLorelei.Prng

  # Upstream Lorelei draws on a fixed 980×980 canvas with its origin at 0,0.
  @size 980
  @center div(@size, 2)

  @svg_open ~s|<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 #{@size} #{@size}" | <>
              ~s|fill="none" shape-rendering="auto"|

  # Licence notice of the design, as embedded by upstream in every avatar.
  @metadata ~s|<metadata xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#" | <>
              ~s|xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" | <>
              ~s|xmlns:dc="http://purl.org/dc/elements/1.1/" | <>
              ~s|xmlns:dcterms="http://purl.org/dc/terms/">| <>
              "<rdf:RDF><rdf:Description>" <>
              "<dc:title>Lorelei</dc:title>" <>
              "<dc:creator>Lisa Wischofsky</dc:creator>" <>
              ~s|<dc:source xsi:type="dcterms:URI">| <>
              "https://www.figma.com/community/file/1198749693280469639</dc:source>" <>
              ~s|<dcterms:license xsi:type="dcterms:URI">| <>
              "https://creativecommons.org/publicdomain/zero/1.0/</dcterms:license>" <>
              "<dc:rights>Remix of „Lorelei” " <>
              "(https://www.figma.com/community/file/1198749693280469639) " <>
              "by „Lisa Wischofsky”, licensed under „CC0 1.0” " <>
              "(https://creativecommons.org/publicdomain/zero/1.0/)</dc:rights>" <>
              "</rdf:Description></rdf:RDF></metadata>"

  @body_open ~s|<g transform="translate(10 -60)">|

  @spec generate(String.t(), map()) :: iodata()
  def generate(seed, options) do
    prng = Prng.new(seed)

    {components, prng} = pick_components(prng, options)
    {colors, prng} = pick_colors(prng, options)
    colors = whiten_mouth_under_beard(components, colors)

    body =
      [
        [@body_open, Components.render(components, :hair, colors), "</g>"],
        [@body_open, Components.render(components, :hair_accessories, colors), "</g>"]
      ]
      |> scale(options.scale)
      |> flip(options.flip)
      |> rotate(options.rotate)
      |> translate(options.translate_x, options.translate_y)
      |> background(pick_background(prng, options))
      |> clip(options.radius, options.clip)

    [@svg_open, size(options.size), ">", @metadata, body, "</svg>"]
  end

  # -- selection (lorelei: getComponents.js, getColors.js, onPostCreate.js) --

  defp pick_components(prng, options) do
    {hair, prng} = Prng.pick(prng, options.hair, nil)
    {hair_accessories, prng} = Prng.pick(prng, options.hair_accessories, nil)
    {head, prng} = Prng.pick(prng, options.head, nil)
    {eyes, prng} = Prng.pick(prng, options.eyes, nil)
    {eyebrows, prng} = Prng.pick(prng, options.eyebrows, nil)
    {earrings, prng} = Prng.pick(prng, options.earrings, nil)
    {freckles, prng} = Prng.pick(prng, options.freckles, nil)
    {nose, prng} = Prng.pick(prng, options.nose, nil)
    {beard, prng} = Prng.pick(prng, options.beard, nil)
    {mouth, prng} = Prng.pick(prng, options.mouth, nil)
    {glasses, prng} = Prng.pick(prng, options.glasses, nil)

    {hair_accessories?, prng} = Prng.bool(prng, options.hair_accessories_probability)
    {earrings?, prng} = Prng.bool(prng, options.earrings_probability)
    {freckles?, prng} = Prng.bool(prng, options.freckles_probability)
    {beard?, prng} = Prng.bool(prng, options.beard_probability)
    {glasses?, prng} = Prng.bool(prng, options.glasses_probability)

    components = %{
      hair: hair,
      hair_accessories: if(hair_accessories?, do: hair_accessories),
      head: head,
      eyes: eyes,
      eyebrows: eyebrows,
      earrings: if(earrings?, do: earrings),
      freckles: if(freckles?, do: freckles),
      nose: nose,
      beard: if(beard?, do: beard),
      mouth: mouth,
      glasses: if(glasses?, do: glasses)
    }

    {components, prng}
  end

  defp pick_colors(prng, options) do
    {hair, prng} = pick_color(prng, options.hair_color)
    {skin, prng} = pick_color(prng, options.skin_color)
    {earrings, prng} = pick_color(prng, options.earrings_color)
    {eyebrows, prng} = pick_color(prng, options.eyebrows_color)
    {eyes, prng} = pick_color(prng, options.eyes_color)
    {freckles, prng} = pick_color(prng, options.freckles_color)
    {glasses, prng} = pick_color(prng, options.glasses_color)
    {mouth, prng} = pick_color(prng, options.mouth_color)
    {nose, prng} = pick_color(prng, options.nose_color)
    {hair_accessories, prng} = pick_color(prng, options.hair_accessories_color)

    colors = %{
      hair: hair,
      skin: skin,
      earrings: earrings,
      eyebrows: eyebrows,
      eyes: eyes,
      freckles: freckles,
      glasses: glasses,
      mouth: mouth,
      nose: nose,
      hair_accessories: hair_accessories
    }

    {colors, prng}
  end

  defp pick_color(prng, colors) do
    {color, prng} = Prng.pick(prng, colors, "transparent")
    {css_color(color), prng}
  end

  defp css_color("transparent"), do: "transparent"
  defp css_color(hex), do: "#" <> hex

  defp whiten_mouth_under_beard(%{beard: beard}, %{hair: color, mouth: color} = colors)
       when beard != nil,
       do: %{colors | mouth: "#ffffff"}

  defp whiten_mouth_under_beard(_components, colors), do: colors

  # -- background (core: core.js, utils/color.js) --------------------------

  defp pick_background(prng, options) do
    {type, prng} = Prng.pick(prng, options.background_type, "solid")
    {colors, prng} = pick_background_colors(prng, options.background_color, type)

    {min, max} = options.background_rotation |> Tuple.to_list() |> Enum.min_max(fn -> {0, 0} end)
    {rotation, _prng} = Prng.integer(prng, min, max)

    case colors do
      {} -> nil
      {primary} -> background_spec(type, primary, primary, rotation)
      _ -> background_spec(type, elem(colors, 0), elem(colors, 1), rotation)
    end
  end

  # Upstream always advances the generator twice here; only the second step
  # decides the order of three colors or more.
  defp pick_background_colors(prng, colors, type) do
    {_raw, prng} = Prng.next(prng)

    if tuple_size(colors) <= 1 or (tuple_size(colors) == 2 and type == "gradientLinear") do
      {_raw, prng} = Prng.next(prng)
      {colors, prng}
    else
      Prng.shuffle(prng, colors)
    end
  end

  defp background_spec(_type, primary, secondary, _rotation)
       when "transparent" in [primary, secondary],
       do: nil

  defp background_spec(type, primary, secondary, rotation),
    do: {type, css_color(primary), css_color(secondary), rotation}

  # -- transforms (core: utils/svg.js) -------------------------------------

  defp size(nil), do: []

  defp size(size),
    do: [~s| width="|, Integer.to_string(size), ~s|" height="|, Integer.to_string(size), ?"]

  defp scale(body, 100), do: body

  defp scale(body, scale) do
    # Upstream does not shift a body scaled to nothing.
    offset = if scale == 0, do: "0", else: number(@center * ((scale - 100) / 100) * -1)

    [
      ~s|<g transform="translate(|,
      offset,
      " ",
      offset,
      ") scale(",
      number(scale / 100),
      ~s|)">|,
      body,
      "</g>"
    ]
  end

  defp flip(body, false), do: body

  defp flip(body, true),
    do: [~s|<g transform="scale(-1 1) translate(-#{@size} 0)">|, body, "</g>"]

  defp rotate(body, 0), do: body

  defp rotate(body, angle) do
    [
      ~s|<g transform="rotate(|,
      Integer.to_string(angle),
      ~s|, #{@center}, #{@center})">|,
      body,
      "</g>"
    ]
  end

  defp translate(body, 0, 0), do: body

  defp translate(body, x, y) do
    [
      ~s|<g transform="translate(|,
      number(@size * (x / 100)),
      " ",
      number(@size * (y / 100)),
      ~s|)">|,
      body,
      "</g>"
    ]
  end

  defp background(body, nil), do: body

  defp background(body, {"solid", primary, _secondary, _rotation}) do
    [~s|<rect fill="|, primary, ~s|" width="#{@size}" height="#{@size}" x="0" y="0" />|, body]
  end

  defp background(body, {"gradientLinear", primary, secondary, rotation}) do
    [
      ~s|<rect fill="url(#backgroundLinear)" width="#{@size}" height="#{@size}" x="0" y="0" />|,
      ~s|<defs><linearGradient id="backgroundLinear" gradientTransform="rotate(|,
      Integer.to_string(rotation),
      ~s| 0.5 0.5)"><stop stop-color="|,
      primary,
      ~s|"/><stop offset="1" stop-color="|,
      secondary,
      ~s|"/></linearGradient></defs>|,
      body
    ]
  end

  defp clip(body, 0, false), do: body

  defp clip(body, radius, _clip) do
    corner = number(@size * radius / 100)

    [
      ~s|<mask id="viewboxMask"><rect width="#{@size}" height="#{@size}" rx="|,
      corner,
      ~s|" ry="|,
      corner,
      ~s|" x="0" y="0" fill="#fff" /></mask><g mask="url(#viewboxMask)">|,
      body,
      "</g>"
    ]
  end

  # Formats a float as JavaScript does: whole numbers without a decimal part.
  defp number(value) do
    if value == trunc(value), do: Integer.to_string(trunc(value)), else: Float.to_string(value)
  end
end
