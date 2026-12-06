defmodule DicebearLorelei do
  @moduledoc """
  Pure Elixir port of the DiceBear Lorelei avatar style.

  Generates deterministic SVG avatars from a string seed. The output is
  byte-for-byte the one of `@dicebear/core` 9.4.3 with `@dicebear/lorelei`
  9.4.2. The design is by Lisa Wischofsky, licensed under CC0 1.0.

  ## Quick start

      svg = DicebearLorelei.svg("Felix")
      svg = DicebearLorelei.svg("Mia", size: 128, radius: 50)

  ## Options

    * `:size` — pixel size (positive integer or `nil`, default `nil`)
    * `:radius` — border radius percentage (integer 0–50, default 0)
    * `:scale` — scale percentage (integer 0–200, default 100)
    * `:flip` — mirror horizontally (boolean, default `false`)
    * `:rotate` — rotation degrees (integer 0–360, default 0)
    * `:clip` — clip to viewbox (boolean, default `true`)
    * `:translate_x` — horizontal shift percentage (integer -100–100, default 0)
    * `:translate_y` — vertical shift percentage (integer -100–100, default 0)
    * `:background_color` — list of colors, e.g. `["b6e3f4"]` (default `[]`,
      no background)
    * `:background_type` — list of `"solid"` and/or `"gradientLinear"`
    * `:background_rotation` — list of angle integers for gradient rotation
    * `:hair_color`, `:skin_color`, `:eyes_color`, `:eyebrows_color`,
      `:mouth_color`, `:nose_color`, `:glasses_color`, `:earrings_color`,
      `:freckles_color`, `:hair_accessories_color` — lists of colors
    * `:hair`, `:head`, `:eyes`, `:eyebrows`, `:mouth`, `:nose`, `:beard`,
      `:glasses`, `:earrings`, `:freckles`, `:hair_accessories` — lists of
      variant atoms to restrict the PRNG selection pool
    * `:beard_probability`, `:earrings_probability`, `:freckles_probability`,
      `:glasses_probability`, `:hair_accessories_probability` — integer 0–100

  A color is either six hexadecimal digits without the `#` prefix, or
  `"transparent"`. Invalid options raise `ArgumentError` with a descriptive
  message.

  ## Seeds

  The seed must be valid UTF-8, otherwise `ArgumentError` is raised. As
  upstream, only its first 1024 UTF-16 code units select the avatar. The seed
  never appears in the output.

  ## Untrusted input

  The seed may come from anywhere. Options are meant to be set by the
  application: they are validated, and nothing but checked integers, known
  variants and checked colors is written to the SVG, but the size of the lists
  is not limited.

  Every avatar uses the element ids `viewboxMask` and `backgroundLinear`.
  Prefer `data_uri/2` with an `<img>` tag over inlining several avatars that
  differ in `:radius` or background in the same HTML document.
  """

  alias DicebearLorelei.Avatar
  alias DicebearLorelei.Options

  @doc """
  Generates an SVG avatar string for the given seed.

  Returns an SVG document as a UTF-8 string. Raises `ArgumentError` if the
  seed is not valid UTF-8 or if any option is invalid.

  ## Examples

      iex> svg = DicebearLorelei.svg("Felix")
      iex> String.starts_with?(svg, "<svg")
      true

      iex> svg = DicebearLorelei.svg("Mia", size: 64)
      iex> svg =~ ~s(width="64")
      true
  """
  @spec svg(String.t(), keyword()) :: String.t()
  def svg(seed, opts \\ []) when is_binary(seed) and is_list(opts) do
    unless String.valid?(seed) do
      raise ArgumentError, "invalid seed, expected a UTF-8 string"
    end

    seed
    |> Avatar.generate(Options.validate!(opts))
    |> IO.iodata_to_binary()
  end

  @doc """
  Generates a data URI for embedding in HTML `<img>` tags.

  The SVG is percent-encoded as JavaScript's `encodeURIComponent` does. Raises
  `ArgumentError` under the same conditions as `svg/2`.

  ## Examples

      iex> uri = DicebearLorelei.data_uri("Felix")
      iex> String.starts_with?(uri, "data:image/svg+xml;utf8,%3Csvg")
      true
  """
  @spec data_uri(String.t(), keyword()) :: String.t()
  def data_uri(seed, opts \\ []) when is_binary(seed) and is_list(opts) do
    "data:image/svg+xml;utf8," <> URI.encode(svg(seed, opts), &uri_component_char?/1)
  end

  defp uri_component_char?(char), do: URI.char_unreserved?(char) or char in ~c"!'()*"
end
