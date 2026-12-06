# DicebearLorelei

[![Elixir](https://img.shields.io/badge/elixir-~>_1.14-blueviolet.svg)](https://elixir-lang.org/)
[![Hex Version](https://img.shields.io/hexpm/v/dicebear_lorelei.svg)](https://hex.pm/packages/dicebear_lorelei)
[![Hex Docs](https://img.shields.io/badge/hex-docs-lightgreen.svg)](https://hexdocs.pm/dicebear_lorelei/)
[![CI](https://github.com/cyril/dicebear_lorelei.ex/actions/workflows/elixir.yml/badge.svg?branch=main)](https://github.com/cyril/dicebear_lorelei.ex/actions)
[![License](https://img.shields.io/hexpm/l/dicebear_lorelei.svg)](https://github.com/cyril/dicebear_lorelei.ex/blob/main/LICENSE)

Pure Elixir port of the [DiceBear](https://dicebear.com) **Lorelei** avatar style — elegant illustrated vector avatars with detailed hair and facial features.

> Design by [Lisa Wischofsky](https://www.instagram.com/lischi_art/), licensed under [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/).
> Code licensed under MIT.

![Example avatars](https://raw.githubusercontent.com/cyril/dicebear_lorelei.ex/3f82c86c1cf10d16f2bc20f5be10360b5fd070a1/img/banner.svg)

## Installation

Add `dicebear_lorelei` to your dependencies in `mix.exs`:

```elixir
def deps do
  [
    {:dicebear_lorelei, "~> 0.2.0"}
  ]
end
```

## Features

- **Zero dependencies** — pure Elixir, no HTTP calls, no Node.js
- **Deterministic** — same seed always produces the same SVG
- **Identical to upstream** — the SVG and the data URI are byte-for-byte those of `@dicebear/core` 9.4.3 with `@dicebear/lorelei` 9.4.2, checked in the test suite against 1163 avatars rendered by these packages
- **134 SVG variants** — 48 hairstyles, 24 eyes, 27 mouths, 13 eyebrows, 6 noses, 5 glasses, 4 heads, 3 earrings, 2 beards, 1 freckles, 1 hair accessory
- **Fully customizable** — colors, component restrictions, probabilities, size, radius, background, flip, rotate, scale
- **Bounded work** — as upstream, only the first 1024 UTF-16 code units of the seed are hashed, and the PRNG takes a fixed number of steps per avatar
- **Nothing from the seed in the output** — the seed only selects components and colors

## Usage

```elixir
# Generate an SVG string from a seed
svg = DicebearLorelei.svg("Felix")

# With options
svg = DicebearLorelei.svg("player42",
  size: 128,
  radius: 50,
  hair_color: ["8B4513"],
  skin_color: ["FFDAB9"]
)

# As a data URI for <img> tags
uri = DicebearLorelei.data_uri("user@example.com")
```

### In a Phoenix template

```heex
<img src={DicebearLorelei.data_uri(@user.email, size: 64, radius: 50)} alt="Avatar" />
```

Prefer this to inlining the SVG: every avatar uses the element ids `viewboxMask` and `backgroundLinear`, so several inline avatars that differ in `:radius` or background would share the definitions of the first one.

Or generate once and cache:

```elixir
# In your User context
def avatar_svg(user) do
  DicebearLorelei.svg(user.email,
    size: 128,
    radius: 50,
    hair_color: ["2c1810", "4a2c0a", "8B4513", "654321"],
    skin_color: ["f5d0b0", "d4a574", "ffe0bd", "8d5524"]
  )
end
```

## Options

All options are validated at the boundary. Invalid values raise an `ArgumentError` with a descriptive message indicating what was expected and what was received. A seed that is not valid UTF-8 raises an `ArgumentError` too.

Only checked integers, known variants and checked colors are written to the SVG. Options are meant to be set by the application rather than by its users: the size of the lists is not limited.

### Core options

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `:size` | integer | nil | Pixel size (width & height) |
| `:radius` | 0–50 | 0 | Border radius as percentage |
| `:scale` | 0–200 | 100 | Scale percentage |
| `:flip` | boolean | false | Mirror horizontally |
| `:rotate` | 0–360 | 0 | Rotation in degrees |
| `:translate_x` | -100–100 | 0 | Horizontal shift percentage |
| `:translate_y` | -100–100 | 0 | Vertical shift percentage |
| `:background_color` | list | [] | Colors, e.g. `["b6e3f4"]`; none or a `"transparent"` one draws no background |
| `:background_type` | list | ["solid"] | `"solid"` or `"gradientLinear"` |
| `:background_rotation` | list | [0, 360] | Angle range for gradient rotation |
| `:clip` | boolean | true | Clip to viewbox |

### Color options

All color options accept a list of colors: six hexadecimal digits without the `#` prefix, or `"transparent"`. The PRNG picks one, and an empty list means `"transparent"`.

| Option | Default |
|--------|---------|
| `:hair_color` | `["000000"]` |
| `:skin_color` | `["ffffff"]` |
| `:eyes_color` | `["000000"]` |
| `:eyebrows_color` | `["000000"]` |
| `:mouth_color` | `["000000"]` |
| `:nose_color` | `["000000"]` |
| `:glasses_color` | `["000000"]` |
| `:earrings_color` | `["000000"]` |
| `:freckles_color` | `["000000"]` |
| `:hair_accessories_color` | `["000000"]` |

### Component options

Restrict which variants the PRNG can choose from:

```elixir
DicebearLorelei.svg("seed",
  eyes: [:variant01, :variant02, :variant03],
  mouth: [:happy01, :happy02, :happy03],
  hair: [:variant10, :variant20, :variant30]
)
```

Available variants per component:

| Component | Variants |
|-----------|----------|
| `:hair` | `:variant01` .. `:variant48` |
| `:head` | `:variant01` .. `:variant04` |
| `:eyes` | `:variant01` .. `:variant24` |
| `:eyebrows` | `:variant01` .. `:variant13` |
| `:mouth` | `:happy01` .. `:happy18`, `:sad01` .. `:sad09` |
| `:nose` | `:variant01` .. `:variant06` |
| `:beard` | `:variant01`, `:variant02` |
| `:glasses` | `:variant01` .. `:variant05` |
| `:earrings` | `:variant01` .. `:variant03` |
| `:freckles` | `:variant01` |
| `:hair_accessories` | `:flowers` |

### Probability options

Control whether optional components appear (0–100):

| Option | Default |
|--------|---------|
| `:beard_probability` | 5 |
| `:earrings_probability` | 10 |
| `:freckles_probability` | 5 |
| `:glasses_probability` | 10 |
| `:hair_accessories_probability` | 5 |

## Architecture

```
lib/
├── dicebear_lorelei.ex              # Public API
└── dicebear_lorelei/
    ├── avatar.ex                    # Generation (port of core.js and the Lorelei style)
    ├── prng.ex                      # xorshift32 PRNG (JS-compatible)
    ├── options.ex                   # Option schema, defaults and validation
    ├── components.ex                # Rendering of a selected component
    └── components/                  # Generated: one module per component
        ├── hair.ex                  # 48 variants
        ├── head.ex                  # 4 variants (composes the face)
        ├── eyes.ex                  # 24 variants
        ├── eyebrows.ex              # 13 variants
        ├── mouth.ex                 # 27 variants
        ├── nose.ex                  # 6 variants
        ├── beard.ex                 # 2 variants
        ├── glasses.ex               # 5 variants
        ├── earrings.ex              # 3 variants
        ├── freckles.ex              # 1 variant
        └── hair_accessories.ex      # 1 variant
scripts/
├── extract_svg_data.mjs             # Regenerates lib/dicebear_lorelei/components/
└── generate_fixtures.mjs            # Regenerates test/fixtures/upstream.terms
```

### Component composition

The rendering follows the same nesting as the original:

```
hair (SVG paths + color) → embeds head
  head (SVG paths + skin color) → embeds:
    ├── eyes
    ├── eyebrows
    ├── earrings (conditional)
    ├── freckles (conditional)
    ├── nose
    ├── beard (conditional)
    ├── mouth
    └── glasses (conditional)
```

## Following upstream

The component modules and the test fixtures are generated from the npm packages:

```bash
npm install --no-save @dicebear/core@9.4.3 @dicebear/lorelei@9.4.2
node scripts/extract_svg_data.mjs
node scripts/generate_fixtures.mjs
mix format
mix test
```

The fixtures are digests of avatars rendered by upstream. After an upgrade, `mix test` fails wherever the port no longer renders the same bytes.

## License

- **Code**: MIT
- **Avatar design**: [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) by Lisa Wischofsky
